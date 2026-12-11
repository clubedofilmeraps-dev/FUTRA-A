const http = require('node:http');
const fs = require('node:fs');
const path = require('node:path');
const { app, BrowserWindow } = require('electron');
const ROOT = path.resolve(__dirname, '..');
const MIME = {'.html':'text/html; charset=utf-8','.js':'text/javascript; charset=utf-8','.mjs':'text/javascript; charset=utf-8','.css':'text/css; charset=utf-8','.json':'application/json; charset=utf-8','.svg':'image/svg+xml','.png':'image/png','.jpg':'image/jpeg','.jpeg':'image/jpeg','.webp':'image/webp','.gif':'image/gif','.ico':'image/x-icon','.mp3':'audio/mpeg','.wav':'audio/wav','.woff2':'font/woff2'};
function startLocalServer(){return new Promise((resolve,reject)=>{
const server=http.createServer((req,res)=>{let pathname;try{pathname=decodeURIComponent(new URL(req.url,'http://127.0.0.1').pathname)}catch{res.writeHead(400).end('Bad request');return}
const relative=pathname==='/'?'/html/index.html':pathname;const target=path.resolve(ROOT,'.'+relative);
if(target!==ROOT&&!target.startsWith(ROOT+path.sep)){res.writeHead(403).end('Forbidden');return}
fs.stat(target,(err,stat)=>{if(err||!stat.isFile()){res.writeHead(404).end('Not found');return}
res.writeHead(200,{'Content-Type':MIME[path.extname(target).toLowerCase()]||'application/octet-stream','Cache-Control':'no-store'});fs.createReadStream(target).pipe(res)})});
server.once('error',reject);server.listen(0,'127.0.0.1',()=>resolve({server,port:server.address().port}))})}
app.whenReady().then(async()=>{const {server,port}=await startLocalServer();const win=new BrowserWindow({width:1440,height:900,minWidth:1000,minHeight:650,backgroundColor:'#10151d',autoHideMenuBar:true,webPreferences:{contextIsolation:true,nodeIntegration:false}});win.loadURL('http://127.0.0.1:'+port+'/html/index.html');app.on('before-quit',()=>server.close())});
app.on('window-all-closed',()=>{if(process.platform!=='darwin')app.quit()});
