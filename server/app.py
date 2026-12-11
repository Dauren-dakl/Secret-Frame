"""Secret Frame collection service. Run python server/app.py."""
import hashlib,hmac,json,os,re,secrets,sqlite3,time
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from urllib.parse import urlparse
from contextlib import closing
DB=os.getenv('FRAME_DB',os.path.join(os.path.dirname(__file__),'frames.sqlite'))
def connect():
 db=sqlite3.connect(DB,timeout=10);db.execute('PRAGMA foreign_keys=ON');return db
def init():
 with closing(connect()) as db,db:
  db.executescript('CREATE TABLE IF NOT EXISTS users(id INTEGER PRIMARY KEY,name TEXT UNIQUE,salt BLOB,hash BLOB); CREATE TABLE IF NOT EXISTS tokens(hash TEXT PRIMARY KEY,owner INTEGER REFERENCES users(id),expires INTEGER); CREATE TABLE IF NOT EXISTS decks(owner INTEGER REFERENCES users(id),id TEXT,body TEXT,PRIMARY KEY(owner,id));')
def digest(t):return hashlib.sha256(t.encode()).hexdigest()
class Handler(BaseHTTPRequestHandler):
 def send(self,status,data=None):
  b=json.dumps(data,ensure_ascii=False).encode() if data is not None else b'';self.send_response(status);self.send_header('Content-Type','application/json; charset=utf-8');self.send_header('Content-Length',str(len(b)));self.end_headers();self.wfile.write(b)
 def route(self):
  path=urlparse(self.path).path;verb=self.command
  try:
   size=int(self.headers.get('Content-Length','0'))
   if not 0<=size<=131072:return self.send(413)
   j=json.loads(self.rfile.read(size)) if size else {}
   if not isinstance(j,dict):return self.send(400)
   with closing(connect()) as db,db:
    if path in ('/login','/register') and verb=='POST':
     u,p=j.get('name'),j.get('password')
     if not isinstance(u,str) or not isinstance(p,str) or not 2<=len(u.strip())<=50 or not 8<=len(p)<=128:return self.send(400)
     u=u.strip().casefold()
     if path=='/register':
      salt=os.urandom(16);hashed=hashlib.scrypt(p.encode(),salt=salt,n=16384,r=8,p=1)
      try:db.execute('INSERT INTO users(name,salt,hash) VALUES(?,?,?)',(u,salt,hashed))
      except sqlite3.IntegrityError:return self.send(409)
     row=db.execute('SELECT id,salt,hash FROM users WHERE name=?',(u,)).fetchone()
     if row is None or not hmac.compare_digest(row[2],hashlib.scrypt(p.encode(),salt=row[1],n=16384,r=8,p=1)):return self.send(401)
     t=secrets.token_urlsafe(32);db.execute('INSERT INTO tokens VALUES(?,?,?)',(digest(t),row[0],int(time.time())+86400*7));return self.send(200,{'token':t})
    t=digest(self.headers.get('Authorization','').removeprefix('Bearer '));row=db.execute('SELECT owner FROM tokens WHERE hash=? AND expires>?',(t,int(time.time()))).fetchone()
    if not row:return self.send(401)
    owner=row[0]
    if path=='/logout' and verb=='POST':db.execute('DELETE FROM tokens WHERE hash=?',(t,));return self.send(204)
    if path=='/decks' and verb=='GET':return self.send(200,[json.loads(r[0]) for r in db.execute('SELECT body FROM decks WHERE owner=? ORDER BY rowid',(owner,))])
    if path=='/decks' and verb=='POST' or re.fullmatch(r'/decks/[\w-]+',path) and verb=='PUT':
     key=j.get('id');title=j.get('title');pairs=j.get('pairs');custom=j.get('custom',[])
     if not isinstance(key,str) or not re.fullmatch(r'[\w-]{1,80}',key) or not isinstance(title,str) or not 1<=len(title.strip())<=80 or not isinstance(pairs,list) or len(pairs)>500 or not all(isinstance(x,str) and re.fullmatch(r'p\d{3}',x) for x in pairs) or not isinstance(custom,list) or len(custom)>100 or not (pairs or custom):return self.send(400)
     def valid(p):return isinstance(p,dict) and all(isinstance(p.get(k),str) and 0<len(p[k])<=300 for k in ('id','name','series')) and (p.get('image') is None or isinstance(p['image'],str) and p['image'].startswith('https://'))
     if not all(isinstance(c,list) and len(c)==2 and all(valid(v) for v in c) and c[0]['id']!=c[1]['id'] for c in custom):return self.send(400)
     if verb=='PUT':
      if path!='/decks/'+key:return self.send(400)
      if not db.execute('UPDATE decks SET body=? WHERE owner=? AND id=?',(json.dumps(j),owner,key)).rowcount:return self.send(404)
     else:
      try:db.execute('INSERT INTO decks VALUES(?,?,?)',(owner,key,json.dumps(j)))
      except sqlite3.IntegrityError:return self.send(409)
     return self.send(201 if verb=='POST' else 200,j)
    if path.startswith('/decks/') and verb=='DELETE':
     n=db.execute('DELETE FROM decks WHERE owner=? AND id=?',(owner,path[7:])).rowcount;return self.send(204 if n else 404)
    self.send(404)
  except (ValueError,UnicodeError):self.send(400)
 do_GET=do_POST=do_PUT=do_DELETE=route
if __name__=='__main__':
 init();ThreadingHTTPServer(('0.0.0.0',int(os.getenv('PORT','3000'))),Handler).serve_forever()
