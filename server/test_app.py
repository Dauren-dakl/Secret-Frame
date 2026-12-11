"""Local HTTP acceptance test for the collection service."""

import json
import tempfile
import threading
import unittest
from pathlib import Path
from urllib.error import HTTPError
from urllib.request import Request, urlopen

import app


class CollectionServiceTest(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        original_db = app.DB
        self.addCleanup(temporary.cleanup)
        self.addCleanup(setattr, app, "DB", original_db)
        app.DB = str(Path(temporary.name) / "test.sqlite")
        app.init()
        self.server = app.ThreadingHTTPServer(("127.0.0.1", 0), app.Handler)
        self.base = f"http://127.0.0.1:{self.server.server_port}"
        worker = threading.Thread(target=self.server.serve_forever)
        worker.start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(worker.join, 5)
        self.addCleanup(self.server.shutdown)

    def request(self, method, path, body=None, token=None):
        headers = {"Content-Type": "application/json"}
        if token is not None:
            headers["Authorization"] = f"Bearer {token}"
        data = json.dumps(body).encode() if body is not None else None
        request = Request(self.base + path, method=method, headers=headers, data=data)
        try:
            response = urlopen(request, timeout=5)
        except HTTPError as error:
            response = error
        with response:
            content = response.read()
            return response.code, json.loads(content) if content else None

    def test_auth_owner_isolation_and_full_deck_crud(self):
        first = {"name": "Exam Dauren", "password": "demo-pass-1"}
        second = {"name": "Exam Samira", "password": "demo-pass-2"}
        self.assertEqual(self.request("GET", "/decks")[0], 401)
        self.assertEqual(self.request("POST", "/register", first)[0], 200)
        self.assertEqual(self.request("POST", "/register", first)[0], 409)
        self.assertEqual(
            self.request("POST", "/login", {**first, "password": "incorrect"})[0],
            401,
        )
        status, owner = self.request("POST", "/login", first)
        self.assertEqual(status, 200)
        status, other = self.request("POST", "/register", second)
        self.assertEqual(status, 200)
        own_token, other_token = owner["token"], other["token"]
        deck = {"id": "exam", "title": "Naruto", "pairs": ["p001"]}
        self.assertEqual(self.request("POST", "/decks", deck, own_token), (201, deck))
        self.assertEqual(self.request("GET", "/decks", token=own_token), (200, [deck]))
        self.assertEqual(self.request("GET", "/decks", token=other_token), (200, []))
        self.assertEqual(
            self.request("DELETE", "/decks/exam", token=other_token)[0], 404
        )
        updated = {**deck, "title": "Anime"}
        self.assertEqual(
            self.request("PUT", "/decks/exam", updated, own_token), (200, updated)
        )
        self.assertEqual(
            self.request("GET", "/decks", token=own_token), (200, [updated])
        )
        self.assertEqual(self.request("DELETE", "/decks/exam", token=own_token)[0], 204)
        self.assertEqual(self.request("GET", "/decks", token=own_token), (200, []))
        self.assertEqual(self.request("POST", "/logout", token=own_token)[0], 204)
        self.assertEqual(self.request("GET", "/decks", token=own_token)[0], 401)
