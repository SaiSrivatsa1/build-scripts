from pathlib import Path
import hashlib,json,os,re,subprocess,sys
here=Path(__file__).resolve().parent;p=json.loads((here/'native-profile.json').read_text());source=Path.cwd();out=Path(sys.argv[1])/'native-tests';out.mkdir(parents=True,exist_ok=True);receipt=dict(passed=False,package=p['package'],scope=p['scope'],commands=[],separate_wheel_verification=False)
def run(cmd,name,cwd=source):
 result=subprocess.run(cmd,cwd=cwd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True);(out/name).write_text(result.stdout);print(result.stdout,flush=True);receipt['commands'].append(dict(command=cmd,exit_code=result.returncode,log=name));assert result.returncode==0,cmd;return result.stdout
try:
 commit=run(['git','rev-parse','HEAD'],'source-commit.txt').strip();assert commit==p['commit'];receipt['source_commit']=commit
 if p['kind']=='cmake':
  inventory=json.loads(run(['/usr/bin/ctest','--test-dir','build','--show-only=json-v1'],'ctest-discovery.json'));assert len(inventory['tests'])>=p['min_tests'];receipt['ctest_count']=len(inventory['tests'])
  if p['package']=='utf8proc':
   receipt['fixtures']={}
   for name in ['NormalizationTest','GraphemeBreakTest']:
    f=source/'build/data'/(name+'.txt');data=f.read_bytes();assert (name+'-13.0.0.txt').encode() in data[:300];assert sum(bool(line.strip()) and not line.startswith(b'#') for line in data.splitlines())>100;receipt['fixtures'][name]=hashlib.sha256(data).hexdigest()
  run(['/usr/bin/ctest','--test-dir','build','--output-on-failure','--no-tests=error','-V'],'ctest.log')
 elif p['kind']=='lmdb':run(['make','test'],'make-test.log',source/'libraries/liblmdb')
 else:
  text=run(['make','check'],'make-check.log')
  if p['package']=='nettle':assert re.search(r'All [1-9][0-9]* tests passed',text)
  if p['package']=='unixodbc':
   receipt['upstream_test_count']='not established; make check alone is not a suite-count claim'
   prefix=source/'native-install';exe=out/'odbc-smoke';run(['/usr/bin/gcc',str(here/'odbc_smoke.c'),'-I'+str(prefix/'include'),'-L'+str(prefix/'lib'),'-Wl,-rpath,'+str(prefix/'lib'),'-lodbc','-o',str(exe)],'smoke-compile.log');run([str(exe)],'native-api-smoke.log')
 receipt['passed']=True
finally:(out/'receipt.json').write_text(json.dumps(receipt,indent=2)+'\n')
