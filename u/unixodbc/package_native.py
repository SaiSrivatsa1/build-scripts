from pathlib import Path
import json,os,subprocess,sys
here=Path(__file__).resolve().parent;source=Path.cwd();p=json.loads((here/'native-profile.json').read_text());prefix=source/'native-install';project=source/'native-wheel-project'
args=[sys.executable,str(here/'setup.py'),'stage','--artifact',str(prefix),'--source',str(source),'--package-dir',str(here),'--project',str(project),'--module',p['package']]
for name in p['licenses']:args+=['--license-file',name]
subprocess.run(args,check=True)
os.environ.update(NATIVE_WHEEL_MODULE=p['package'],NATIVE_WHEEL_VERSION=p['native_version'])
subprocess.run([sys.executable,'-m','build','--wheel','--no-isolation','--outdir',str(source/'dist')],cwd=project,check=True)
