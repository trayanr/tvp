"""Repair the installed GLR target-CPP boundary after pristine release checks."""

from pathlib import Path
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main(output, cpphs, patch, source_patch):
    documentation = output / 'share/doc/happy'
    templates = output / 'share/happy'
    source = documentation / 'templates/GLR_Lib.hs'
    agreement = json.loads((documentation / 'template-agreement.json').read_text())
    before = {row['name']: sha(templates / row['name']) for row in agreement}
    assert len(before) == 14
    assert all(row['sha256'] == before[row['name']] for row in agreement)
    original_source_sha = sha(source)
    repaired = ['GLR_Lib-ghc', 'GLR_Lib-ghc-debug']
    with tempfile.TemporaryDirectory(prefix='happy-glr-compatibility-', dir='.') as directory:
        root = Path(directory).resolve()
        (root / 'templates').mkdir()
        (root / 'data').mkdir()
        shutil.copyfile(source, root / 'templates/GLR_Lib.hs')
        result = subprocess.run([patch, '--batch', '--fuzz=0', '-p1', '-i', str(source_patch)],
                                cwd=root, capture_output=True, text=True, timeout=30)
        if result.returncode or re.search(r'fuzz|offset', result.stdout + result.stderr, re.I):
            raise RuntimeError(('strict GLR source patch failed', result.stdout, result.stderr))
        patched = root / 'templates/GLR_Lib.hs'
        for name in repaired:
            definitions = ['HAPPY_GHC'] + (['HAPPY_DEBUG'] if name.endswith('-debug') else [])
            subprocess.run([cpphs, '--linepragma', *('-D' + d + '=1' for d in definitions),
                            'templates/GLR_Lib.hs', '-Odata/' + name],
                           cwd=root, check=True, timeout=60)
            target = root / 'data' / name
            text = target.read_text()
            assert re.search(r'^\s*#if\s+__GLASGOW_HASKELL__\s*>=\s*708\s*$', text, re.M)
            for operation in ['ULT', 'GTE', 'UEQ']:
                assert len(re.findall(r'^\s*#define\s+' + operation + r'\(n,m\)', text, re.M)) == 2
            assert text.count('isTrue#') == 3
            shutil.copyfile(target, templates / name)
        provenance = documentation / 'glr-compatibility'
        provenance.mkdir()
        shutil.copyfile(source_patch, provenance / source_patch.name)
        shutil.copyfile(patched, provenance / 'GLR_Lib.patched.hs')
        patched_source_sha = sha(patched)
    after = {name: sha(templates / name) for name in before}
    assert {name for name in before if before[name] != after[name]} == set(repaired)
    assert sha(source) == original_source_sha
    evidence = {
        'version': '1.19.12',
        'reason': 'Defer comparison primitive result types to the consumer GHC CPP pass.',
        'targetBoundary': '__GLASGOW_HASKELL__ >= 708',
        'pristineSourceSHA256': original_source_sha,
        'patchedSourceSHA256': patched_source_sha,
        'patch': source_patch.name,
        'patchSHA256': sha(source_patch),
        'strictPatchOutput': result.stdout,
        'pristineThirteenTemplateAgreementRetained': True,
        'pristineCompiledArtifactRetained': True,
        'changedTemplates': repaired,
        'templates': {name: {'pristineSHA256': before[name], 'installedSHA256': after[name]}
                      for name in before},
    }
    (documentation / 'glr-compatibility.json').write_text(json.dumps(evidence, indent=2) + '\n')


if __name__ == '__main__':
    if len(sys.argv) != 5:
        raise SystemExit('usage: finalize-glr-1.19.12.py OUTPUT CPPHS PATCH SOURCE_PATCH')
    main(Path(sys.argv[1]), sys.argv[2], sys.argv[3], Path(sys.argv[4]).resolve())
