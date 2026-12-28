# C6 measured workloads

Common status/result/action/error-position projections match before timing. Raw diagnostic presentation differences are retained in compatibility.json. PSLR has no main comparator.

| Version | Workload | LR/LAC | Generation warm median ms | Parse median ms / 2000 | Allocation bytes / 2000 | States | Packed table entries | Source bytes |
|---|---|---|---:|---:|---:|---:|---:|---:|
| main | ordinary | lalr/none | 0.140 | 14.371 | 44293072 | 7 | 4 | 11555 |
| main | ordinary | ielr/none | 0.136 | 14.714 | 44288208 | 7 | 4 | 11555 |
| main | overlap | lalr/none | 0.205 | 2.980 | 8031952 | 8 | 5 | 14198 |
| main | overlap | ielr/none | 0.224 | 2.919 | 8032352 | 8 | 5 | 14198 |
| main | recovery-valid | lalr/none | 0.117 | 1.306 | 3678592 | 7 | 5 | 12530 |
| main | recovery-valid | ielr/none | 0.117 | 1.321 | 3680352 | 7 | 5 | 12530 |
| main | recovery-malformed | lalr/none | 0.118 | 3.340 | 8415936 | 7 | 5 | 12530 |
| main | recovery-malformed | ielr/none | 0.122 | 3.355 | 8415392 | 7 | 5 | 12530 |
| current | ordinary | lalr/none | 0.148 | 14.366 | 44292928 | 7 | 4 | 14743 |
| current | ordinary | ielr/none | 0.147 | 14.853 | 44279680 | 7 | 4 | 14743 |
| current | ordinary | pslr/full | 0.225 | 17.765 | 44382288 | 7 | 4 | 19500 |
| current | overlap | lalr/none | 0.239 | 2.991 | 8031824 | 8 | 5 | 17466 |
| current | overlap | ielr/none | 0.235 | 3.064 | 8030080 | 8 | 5 | 17466 |
| current | overlap | pslr/full | 0.408 | 3.267 | 8128288 | 8 | 5 | 22419 |
| current | recovery-valid | lalr/none | 0.129 | 1.313 | 3676336 | 7 | 5 | 15722 |
| current | recovery-valid | ielr/none | 0.126 | 1.289 | 3677920 | 7 | 5 | 15722 |
| current | recovery-valid | pslr/full | 0.211 | 1.354 | 3680400 | 7 | 5 | 20593 |
| current | recovery-malformed | lalr/none | 0.133 | 3.883 | 8959744 | 7 | 5 | 15722 |
| current | recovery-malformed | ielr/none | 0.124 | 3.769 | 8960768 | 7 | 5 | 15722 |
| current | recovery-malformed | pslr/full | 0.223 | 3.990 | 8961600 | 7 | 5 | 20593 |

| Version | Workload | LR | Fresh-process generation median ms | Generation allocation bytes | First parse median µs | First parse allocation bytes |
|---|---|---|---:|---:|---:|---:|
| main | ordinary | lalr | 0.526 | 236672 | 27.92 | 32496 |
| main | ordinary | ielr | 0.199 | 232832 | 21.71 | 31952 |
| main | overlap | lalr | 0.260 | 296384 | 9.38 | 6032 |
| main | overlap | ielr | 0.257 | 295728 | 8.75 | 4208 |
| main | recovery-valid | lalr | 0.137 | 233248 | 6.62 | 2064 |
| main | recovery-valid | ielr | 0.143 | 225264 | 7.17 | 2064 |
| main | recovery-malformed | lalr | 0.141 | 228992 | 10.79 | 3664 |
| main | recovery-malformed | ielr | 0.141 | 232624 | 8.96 | 3664 |
| current | ordinary | lalr | 0.535 | 242928 | 17.96 | 34688 |
| current | ordinary | ielr | 0.201 | 232864 | 18.92 | 37984 |
| current | ordinary | pslr | 0.282 | 537616 | 18.62 | 33520 |
| current | overlap | lalr | 0.285 | 353584 | 10.08 | 4528 |
| current | overlap | ielr | 0.263 | 367296 | 10.54 | 4528 |
| current | overlap | pslr | 0.486 | 948336 | 12.00 | 8656 |
| current | recovery-valid | lalr | 0.170 | 211392 | 8.25 | 2160 |
| current | recovery-valid | ielr | 0.155 | 242560 | 8.08 | 2032 |
| current | recovery-valid | pslr | 0.231 | 607472 | 8.00 | 2048 |
| current | recovery-malformed | lalr | 0.137 | 217168 | 14.92 | 7296 |
| current | recovery-malformed | ielr | 0.142 | 233024 | 14.29 | 7296 |
| current | recovery-malformed | pslr | 0.235 | 617616 | 13.38 | 7296 |
