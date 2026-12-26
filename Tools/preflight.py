"""Offline macOS verification. Never echo profile contents or subprocess errors."""
import datetime,pathlib,subprocess,sys,tempfile
from verify import verify,metadata,check
def run(*cmd):
 return subprocess.run(cmd,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,check=True).stdout
def validate(bundle,profile,ent,group,now):
 check(profile["ExpirationDate"]>now,"profile expired")
 team=ent["com.apple.developer.team-identifier"]
 allowed=profile["Entitlements"]
 check(team in profile["TeamIdentifier"] and team==allowed["com.apple.developer.team-identifier"],"team authorization")
 appid=ent["application-identifier"]
 check(any(appid==prefix+"."+bundle for prefix in profile["ApplicationIdentifierPrefix"]),"signed identifier")
 # Require explicit App IDs for the full build.
 check(allowed["application-identifier"]==appid,"explicit profile identifier")
 key="com.apple.security.application-groups"
 if group:
  check(set(ent.get(key,[]))=={group} and group in allowed.get(key,[]),"selected group authorization")
 else:check(not ent.get(key),"unexpected solo group")
 check(not ent.get("get-task-allow",False),"debug signing")
 return team
def main():
 import plistlib
 with tempfile.TemporaryDirectory() as temp:
  run("ditto","-x","-k",sys.argv[1],temp)
  apps=list(pathlib.Path(temp,"Payload").glob("*.app"))
  check(len(apps)==1,"app count")
  solo="--solo" in sys.argv[2:]
  targets=verify(apps[0],solo)
  group=None if solo else metadata(apps[0])["SharedGroup"]
  if group:
   check(len(sys.argv)==3 and group==sys.argv[2],"expected allocated group")
  teams=set()
  for index,target in enumerate(targets):
   print("Checking extension" if index else "Checking host")
   run("codesign","--verify","--strict",str(target))
   profile=plistlib.loads(run("security","cms","-D","-i",str(target/"embedded.mobileprovision")))
   ent=plistlib.loads(run("codesign","-d","--entitlements",":-",str(target)))
   teams.add(validate(metadata(target)["CFBundleIdentifier"],profile,ent,group,datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)))
  check(len(teams)==1,"team mismatch")
  print("PASS static checks only")
if __name__=="__main__":
 try:main()
 except Exception:sys.exit("FAIL unreadable IPA, signature, profile, required field or tool")
