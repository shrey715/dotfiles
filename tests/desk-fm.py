# desk-fm in a locked box: only /box and /far (another drive) can be written to
import os, subprocess, pathlib, json, time
B="/desk-fm"; H=pathlib.Path("/box/home"); H.mkdir(parents=True); far=pathlib.Path("/far")
E={**os.environ,"HOME":str(H),"XDG_DATA_HOME":str(H/"data"),"XDG_STATE_HOME":str(H/"state")}
bad=0
def ok(name, yes, more=""):
    global bad
    print(("  ok   " if yes else "  BAD  ")+name, "" if yes else str(more)[:300]); bad+=not yes
def fm(*a, files=(), say=()):
    data=b"".join(os.fsencode(str(f))+b"\0" for f in files)+(b"\0" if files else b"")+"".join(w+"\n" for w in say).encode()
    p=subprocess.run([B,*map(str,a)],input=data,capture_output=True,env=E); L=[json.loads(l) for l in p.stdout.decode().splitlines() if l.startswith("{")]
    return next((l["end"] for l in L if "end" in l),{}), L
def tree(p): return sorted((str(f.relative_to(p)), "L"+os.readlink(f) if f.is_symlink() else "D" if f.is_dir() else f.read_bytes()) for f in p.rglob("*"))
odd="we ird\n\"n\u00e4me.txt"
w=pathlib.Path("/box/w"); (w/"a/deep").mkdir(parents=True); (w/"b").mkdir(); (w/"a/one.txt").write_text("one"); (w/"a/deep/two.bin").write_bytes(os.urandom(3000000)); os.symlink("one.txt",w/"a/link"); (w/odd).write_text("x"); os.utime(w/"a/one.txt",(1e9,1e9)); os.chmod(w/"a/one.txt",0o640); was=tree(w)
e,_=fm("copy",w/"b",files=[w/"a",w/odd]); ok("copy a folder and a strange name", tree(w/"b/a")==tree(w/"a") and (w/"b"/odd).exists() and not e["failed"], e)
s=(w/"b/a/one.txt").stat(); ok("times and rights go along", s.st_mtime==1e9 and s.st_mode&0o777==0o640)
fm("undo"); ok("undo copy", tree(w)==was); fm("redo"); ok("redo copy", tree(w/"b/a")==tree(w/"a")); fm("undo"); ok("undo again", tree(w)==was)
fm("move",w/"b",files=[w/"a"]); ok("move", not (w/"a").exists() and (w/"b/a/deep/two.bin").exists()); fm("undo"); ok("undo move", tree(w)==was)
fm("trash",files=[w/"a"]); ok("trash", not (w/"a").exists()); fm("undo"); ok("undo trash", tree(w)==was)
fm("rename",files=[w/"a",w/"c"]); ok("rename",(w/"c").exists()); fm("undo"); ok("undo rename",tree(w)==was)
(w/"1").write_text("1");(w/"2").write_text("2"); e,_=fm("rename",files=[w/"1",w/"2",w/"2",w/"1"]); ok("names change places",(w/"1").read_text()=="2" and (w/"2").read_text()=="1",e); fm("undo"); ok("and back",(w/"1").read_text()=="1",(w/"1").read_text())
e,_=fm("rename",files=[w/"1",w/"2"]); ok("rename never replaces", e["bad"]==1 and (w/"2").read_text()=="2")
(w/"b/1").write_text("old"); os.utime(w/"b/1",(1e9,1e9)); q=[l for l in fm("copy",w/"b",files=[w/"1"],say=["skip"])[1] if "ask" in l]; ok("asks, and skip", q and q[0]["ask"]["same"] is False and (w/"b/1").read_text()=="old",q)
fm("copy",w/"b",files=[w/"1"],say=["rename"]); ok("keep both",(w/"b/1").read_text()=="old" and (w/"b/1 (2)").read_text()=="1",os.listdir(w/"b")); fm("undo"); ok("undo keep both", not (w/"b/1 (2)").exists())
fm("copy",w/"b",files=[w/"1"],say=["replace"]); ok("replace",(w/"b/1").read_text()=="1"); fm("undo"); ok("undo brings the old one back", (w/"b/1").read_text()=="old")
fm("copy",w/"b",files=[w/"1"],say=["newer all"]); ok("the newer one wins",(w/"b/1").read_text()=="1"); fm("undo"); os.utime(w/"b/1",(4e9,4e9)); fm("copy",w/"b",files=[w/"1"],say=["newer"]); ok("an older one doesn't",(w/"b/1").read_text()=="old")
fm("move",w/"b",files=[w/"1"],say=["replace"]); ok("move and replace",(w/"b/1").read_text()=="1" and not (w/"1").exists()); fm("undo"); ok("undo that",(w/"b/1").read_text()=="old" and (w/"1").read_text()=="1")
fm("copy",w/"b",files=[w/"1"]); ok("nobody answers: skip",(w/"b/1").read_text()=="old")
(w/"twin").write_text("zz"); (w/"b/twin").write_text("zz"); q=[l for l in fm("copy",w/"b",files=[w/"twin"],say=["skip"])[1] if "ask" in l]; ok("says when both are the same", q[0]["ask"]["same"])
(w/"b/a/deep").mkdir(parents=True);(w/"b/a/one.txt").write_text("other");(w/"b/a/mine").write_text("m"); st=tree(w)
e,_=fm("copy",w/"b",files=[w/"a"],say=["replace","skip"]); ok("merge folders, keep mine",(w/"b/a/one.txt").read_text()=="other" and (w/"b/a/deep/two.bin").exists() and (w/"b/a/mine").exists(), e); fm("undo"); ok("undo merge",tree(w)==st)
e,_=fm("move",w/"b",files=[w/"a"],say=["replace","replace all"]); ok("merge by moving", not (w/"a").exists() and (w/"b/a/one.txt").read_text()=="one",[e,tree(w/"a") if (w/"a").exists() else 0]); fm("undo"); ok("undo that merge",tree(w)==st, [x[0] for x in set(map(str,tree(w)))^set(map(str,st))])
e,_=fm("copy",w/"a/deep",files=[w/"a"]); ok("a folder doesn't go into itself", e["bad"]==1 and not (w/"a/deep/a").exists())
fm("copy",w,files=[w/"1"]); fm("copy",w,files=[w/"1 (2)"]); ok("copies beside itself",(w/"1 (2)").exists() and (w/"1 (3)").exists(),os.listdir(w))
os.symlink("/nowhere",w/"broken"); fm("copy",w/"b",files=[w/"broken"]); ok("a link to nothing",os.readlink(w/"b/broken")=="/nowhere")
(w/"secret").write_text("s"); os.chmod(w/"secret",0); e,_=fm("copy",w/"b",files=[w/"secret",w/"2"]); ok("one can't be read, the rest goes on",e["bad"]==1 and (w/"b/2").exists(),e); os.chmod(w/"secret",0o600)
print("  drives differ:", os.stat(far).st_dev!=os.stat(w).st_dev)
e,_=fm("move",far,files=[w/"a"]); ok("move to another drive",not (w/"a").exists() and (far/"a/link").is_symlink() and len((far/"a/deep/two.bin").read_bytes())==3000000,e); fm("undo"); ok("and back",(w/"a/one.txt").read_text()=="one" and (w/"a/one.txt").stat().st_mtime==1e9 and not (far/"a").exists(),[os.listdir(far),os.listdir(w)])
(w/"m").mkdir(); (w/"m/x").write_text("x"); (w/"m/no").write_text("n"); os.chmod(w/"m/no",0); e,_=fm("move",far,files=[w/"m"]); ok("half a move deletes nothing",(w/"m/x").exists() and e["bad"]>=1,e); os.chmod(w/"m/no",0o600)
(w/"big").write_bytes(os.urandom(60_000_000)); e,_=fm("copy",far,files=[w/"big"],say=["cancel"]); ok("cancel leaves nothing", e.get("stopped") and not [f for f in os.listdir(far) if "big" in f], [e,os.listdir(far)])
(w/"vast").write_bytes(b""); os.truncate(w/"vast",900_000_000); e,_=fm("copy",far,files=[w/"vast"]); ok("too large is said before it begins", "space" in str(e["failed"]) and not (far/"vast").exists(), e); os.unlink(w/"vast")
t0=time.time(); fm("copy",w/"b",files=[w/"big"]); print(f"  60 MB copied in {(time.time()-t0)*1000:.0f} ms")
fm("trash",files=[w/"2"]); p=subprocess.run([B,"trashed"],capture_output=True,env=E).stdout; f=[x for x in p.split(b"\0") if x.endswith(b"/files/2")][0].decode(); ok("the trash is listed",str(w/"2").encode() in p); fm("restore",files=[f]); ok("restore",(w/"2").read_text()=="2")
(w/"ro/in").mkdir(parents=True); (w/"ro/in/f").write_text("f"); os.chmod(w/"ro/in",0o500); fm("trash",files=[w/"ro"]); e,_=fm("empty"); ok("empty the trash, write-protected folders too",os.listdir(H/"data/Trash/files")==[] and os.listdir(H/"data/Trash/info")==[],e); ok("the rest is untouched", (w/"a/one.txt").exists() and (w/"big").exists())
fm("mkdir",w/"new"); ok("new folder",(w/"new").is_dir()); fm("undo"); ok("undo it",not (w/"new").exists()); print("  ",subprocess.run([B,"last"],capture_output=True,env=E).stdout.decode().strip())
r=subprocess.run([B,"list",str(w)],capture_output=True).stdout; ok("list",len([x for x in r.split(b"\0") if x])==len(os.listdir(w)))
many=pathlib.Path("/box/many"); many.mkdir(); [(many/f"f{i}").touch() for i in range(20000)]
for n,c in (("ours",[B,"list",str(many)]),("find",["find",str(many),"-mindepth","1","-maxdepth","1","-printf","%y%Y\\t%s\\t%T@\\t%f\\0"])): t0=time.time(); subprocess.run(c,capture_output=True); print(f"  20000 files listed, {n}: {(time.time()-t0)*1000:.0f} ms")
print("BAD:",bad)
