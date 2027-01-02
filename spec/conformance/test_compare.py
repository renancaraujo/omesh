#!/usr/bin/env python3
"""Checks that compare.py fails every render with a mistake.

Has the generator draw the renders again with one mistake at a time, into a
temporary folder. The mistakes are in generate/lib/defects.dart. Needs Flutter;
`compare.py --self-test` does a smaller check without it.
"""
import concurrent.futures
import os
import subprocess
import sys
import tempfile

import compare


def main():
    kinds = {
        os.path.basename(render["file"]): render["kind"]
        for render in compare.load_renders()
    }
    with tempfile.TemporaryDirectory() as out:
        subprocess.run(
            [
                "flutter",
                "test",
                f"--dart-define=OUT={out}",
                "--dart-define=DEFECTS=true",
            ],
            cwd=os.path.join(compare.HERE, "generate"),
            check=True,
            timeout=600,
        )
        cases = [
            (mistake, name)
            for mistake in sorted(os.listdir(out))
            for name in sorted(os.listdir(os.path.join(out, mistake)))
        ]
        if not cases:
            print("the generator wrote no renders")
            return 1
        paths = [
            (os.path.join(compare.HERE, "renders", name), os.path.join(out, mistake, name))
            for mistake, name in cases
        ]
        failed = {}
        passed = 0
        with concurrent.futures.ProcessPoolExecutor() as pool:
            for (mistake, name), measured in zip(
                cases, pool.map(compare.compare_files, paths)
            ):
                failed.setdefault(mistake, 0)
                if compare.passes(kinds[name], measured):
                    passed += 1
                    print(f"{mistake}: {name} passes: {compare.describe(measured)}")
                else:
                    failed[mistake] += 1
    for mistake, count in failed.items():
        print(f"{mistake:16} {count} fail")
    print(f"\n{sum(failed.values())} wrong renders fail, {passed} pass")
    return 1 if passed else 0


if __name__ == "__main__":
    sys.exit(main())
