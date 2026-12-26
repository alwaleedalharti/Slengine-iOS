import pathlib,plistlib,sys
def check(ok,reason):
 if not ok: raise SystemExit('FAIL '+reason)
def metadata(root):
 return plistlib.loads((root/'Info.plist').read_bytes())
def verify(app,solo=False):
 h=metadata(app)
 ext=list((app/'PlugIns').glob('*.appex'))
 check(len(ext)==(0 if solo else 1),'extension count')
 if solo:return [app]
 e=metadata(ext[0])
 check(e['CFBundleIdentifier'].startswith(h['CFBundleIdentifier']+'.') and h['BroadcastID']==e['CFBundleIdentifier'],'extension identifier or picker')
 check(h['SharedGroup']==e['SharedGroup'] and h['SharedGroup'].startswith('group.'),'configured group')
 n=e['NSExtension']
 check(n['NSExtensionPointIdentifier']=='com.apple.broadcast-services-upload' and n['NSExtensionAttributes']['RPBroadcastProcessMode']=='RPBroadcastProcessModeSampleBuffer' and n['NSExtensionPrincipalClass'].endswith('.SampleHandler'),'ReplayKit metadata')
 return [app,ext[0]]
if __name__=='__main__':
 app=pathlib.Path(sys.argv[1])
 solo=sys.argv[2]=='PictureOnly'
 bundles=verify(app,solo)
 h=metadata(app)
 check(h['CFBundlePackageType']=='APPL' and 'audio' in h['UIBackgroundModes'],'application configuration')
 for b in bundles:
  p=metadata(b)
  check(p['CFBundleIdentifier'] and '$(' not in p['CFBundleIdentifier'],'bundle identifier')
  check(p['CFBundleExecutable']==b.stem and (b/b.stem).is_file(),'main executable')
  print(b.name,p['CFBundleIdentifier'])
 if solo:check('SharedGroup' not in h and 'BroadcastID' not in h,'standalone metadata')
 else:
  check(metadata(bundles[1])['CFBundlePackageType']=='XPC!','extension type')
  config=plistlib.loads(pathlib.Path('Config/Group.entitlements').read_bytes())
  check(config['com.apple.security.application-groups']==['$(APP_GROUP_ID)'],'group config')
  check(pathlib.Path('project.yml').read_text().count('CODE_SIGN_ENTITLEMENTS: Config/Group.entitlements')==2,'group targets')
 print('Verified unsigned bundle structure and configuration')
