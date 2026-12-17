# reciept-lab-portability

Measurement harness for experiment E016 of the reCIept project: how often does a test suite's verdict on Linux differ from its verdict on macOS, Windows and other toolchain versions?

This repository contains only our own workflow files, scripts and commit lists. The workflows check out public upstream repositories at pinned commits with `actions/checkout` (`repository:` + `ref:`) and run their test suites; no third-party code is stored here. Every job ends green; the real verdict goes to an artifact and a commit status.
