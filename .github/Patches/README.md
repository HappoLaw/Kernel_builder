# Patch inventory

Patch files in this directory are build inputs. Before changing or removing one, check its references in the build workflows and confirm the upstream base still matches.

| Patch | Source / base recorded in the patch or workflow | Current use |
| --- | --- | --- |
| `0001-gki-fixup.patch` | `topnotchfreaks/kernel_patches`; workflow downloads the selected revision | Main GKI/CLO, GKICA, and Gemink build workflows. |
| `0001-scripts-sign-builds.patch` | Maintained in this repository | Main GKI/CLO, GKICA, and Gemink build workflows. |
| `bbrv3/bbrv3-plb-gki-clo-5_15.patch` | WildKernels BBRv3/PLB backport, merged from the GKI and CLO ports | Main GKI/CLO, GKICA, and Gemink build workflows. |
| `rtmutex/rtmutex-remove-waiter-use-waiter-task-cve-2026-43499.patch` | Upstream Linux stable fix; patch title identifies CVE-2026-43499 | Main GKI/CLO, GKICA, and Gemink build workflows. |
| `ksun-add-more-managers-support-cryomod.patch` | KernelSU-Next multi-manager base, customized for Cryo (trusts KSUN, pershoot, KowSU, MamboSU, KernelSU, ReSukiSU, SukiSU-Nova, FinaSU; downstream ioctl compat incl. dynamic manager hand-over, signature-priority crowning with negative cache, hard cap of one manager) | KSU manager setup in all three build workflows. |
| `ksun-upstream-multi-manager.patch` | Same multi-manager feature set ported to upstream KernelSU-Next/KernelSU-Next `dev` (c0e44c7): Kbuild LIST replaces SIZE/HASH, `track_throne()` entry point, local `is_lock_held()`, uname helper in supercall.c; pershoot patch above unchanged | `KSUN` (upstream) manager setup in all three build workflows. |
| `ksu-official-multi-manager.patch` | KernelSU Official multi-manager support, maintained in this repository | KSU manager setup in all three build workflows. |
| `kowsu-susfs/kowsu-susfs-9c3618d.patch` | KowSU master at `9c3618d` (noted in the workflow as 2026-11-29) | KowSU + SUSFS path in all three build workflows. |
| `kowsu-susfs/kowsu-susfs-44758e1.patch` | KowSU revision `44758e1`; older compatibility patch | KowSU + SUSFS fallback path in all three build workflows. |
| `crypto-lz4kd.patch` | LZ4KD encoder/decoder and crypto compressor (`CONFIG_CRYPTO_LZ4KD`) ported from `topnotchfreaks/kernel_msm-5.15` branch `zepharo`; verified to apply to both the `google` and `codelinaro` bases. Leaves zram untouched: the ROM's zram module selects it via `comp_algorithm`. | Gemink build workflow (input `lz4kdCompressor`). |
| `boefflaWLB.patch` | Boeffla Wakelock Blocker v2.1.0 (flow-aware limiter with `safe_mode`, `grace_ms`, `flow_ms`, hard wakeups untouched). | Main GKI/CLO and Gemink build workflows. |
| `gki_ptrace.patch` | Clears/passes `ptrace_message` to avoid stale PID leaks across ptrace stops/detaches. | Main GKI/CLO and Gemink build workflows. |
| `unicode_bypass_fix_6.1-.patch` | UTF-8 empty-decomposition normalization fix in `fs/unicode/utf8-norm.c`. | Main GKI/CLO and Gemink build workflows. |
| `susfs_stat_fix.rs` | Rust patcher helper used during GKICA SUSFS integration on `fs/stat.c`. | GKICA build workflow. |
| `ds28e16-halt-after-3-reset-failures.patch` | Local DS28E16 reset handling change | Not referenced by the current build workflows. Confirm its intended source and target before wiring it into a build. |

## Maintenance

- Keep the base revision and upstream URL in the patch header or in this table when updating a patch.
- Search all `.github/workflows` files for the patch filename before renaming or deleting it.
- The build workflows currently fetch some patches from repository branches at runtime. Keep those URLs and their branch names aligned with the intended build branch.
- Two KowSU SUSFS patches are retained for different KowSU revisions; do not treat them as interchangeable without checking the matching manager source.
