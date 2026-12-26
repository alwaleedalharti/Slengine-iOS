"""Local packaging and negative signing tests, using synthetic dictionaries only."""
import datetime, pathlib, plistlib, tempfile, unittest
from preflight import validate
from verify import verify
class Signing(unittest.TestCase):
 def setUp(self):
  self.now=datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None)
  self.ent={'application-identifier':'A.test.app','com.apple.developer.team-identifier':'A','com.apple.security.application-groups':['group.test']}
  self.profile=dict(ExpirationDate=self.now+datetime.timedelta(days=1),Entitlements=self.ent.copy(),TeamIdentifier=['A'],ApplicationIdentifierPrefix=['A'])
 def runcheck(self):
  return validate('test.app',self.profile,self.ent,'group.test',self.now)
 def test_valid(self):self.assertEqual(self.runcheck(),'A')
 def test_expired(self):
  self.profile['ExpirationDate']=self.now
  self.assertRaises(SystemExit,self.runcheck)
 def test_team(self):
  self.profile['TeamIdentifier']=['B']
  self.assertRaises(SystemExit,self.runcheck)
 def test_id(self):
  self.profile['Entitlements']['application-identifier']='A.test.ext'
  self.assertRaises(SystemExit,self.runcheck)
 def test_group(self):
  self.ent['com.apple.security.application-groups']=['group.wrong']
  self.assertRaises(SystemExit,self.runcheck)
 def test_layout(self):
  def install(path,name,bundle):
   path.mkdir(parents=True,exist_ok=True)
   x=plistlib.loads(pathlib.Path('Config/'+name+'.plist').read_bytes())
   x.update(CFBundleIdentifier=bundle,SharedGroup='group.test',BroadcastID='test.app.ext')
   (path/'Info.plist').write_bytes(plistlib.dumps(x))
  with tempfile.TemporaryDirectory() as tmp:
   app=pathlib.Path(tmp,'Payload','Test.app')
   install(app,'Host','test.app')
   self.assertRaises(SystemExit,verify,app)
   install(app/'PlugIns'/'Test.appex','Broadcast','test.app.ext')
   self.assertEqual(len(verify(app)),2)
   self.assertRaises(SystemExit,verify,app,True)
if __name__=='__main__':unittest.main()
