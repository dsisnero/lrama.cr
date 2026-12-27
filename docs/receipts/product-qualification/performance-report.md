# C6 measured workloads

Common status/result/action/error-position projections match before timing. Raw diagnostic presentation differences are retained in compatibility.json. PSLR has no main comparator.

| Version | Workload | LR/LAC | Generation warm median ms | Parse median ms / 2000 | Allocation bytes / 2000 | States | Packed table entries | Source bytes |
|---|---|---|---:|---:|---:|---:|---:|---:|
| main | ordinary | lalr/none | 0.160 | 15.171 | 44288224 | 7 | 4 | 11555 |
| main | ordinary | ielr/none | 0.155 | 15.121 | 44288416 | 7 | 4 | 11555 |
| main | overlap | lalr/none | 0.240 | 2.979 | 8032352 | 8 | 5 | 14198 |
| main | overlap | ielr/none | 0.253 | 2.952 | 8032352 | 8 | 5 | 14198 |
| main | recovery-valid | lalr/none | 0.139 | 1.325 | 3679568 | 7 | 5 | 12530 |
| main | recovery-valid | ielr/none | 0.140 | 1.287 | 3678864 | 7 | 5 | 12530 |
| main | recovery-malformed | lalr/none | 0.140 | 3.453 | 8416352 | 7 | 5 | 12530 |
| main | recovery-malformed | ielr/none | 0.141 | 3.378 | 8416208 | 7 | 5 | 12530 |
| current | ordinary | lalr/none | 0.154 | 15.469 | 44296144 | 7 | 4 | 14743 |
| current | ordinary | ielr/none | 0.148 | 15.119 | 44290304 | 7 | 4 | 14743 |
| current | ordinary | pslr/full | 0.216 | 16.735 | 44382640 | 7 | 4 | 19500 |
| current | overlap | lalr/none | 0.232 | 2.900 | 8030608 | 8 | 5 | 17466 |
| current | overlap | ielr/none | 0.240 | 3.025 | 8031872 | 8 | 5 | 17466 |
| current | overlap | pslr/full | 0.416 | 3.140 | 8128032 | 8 | 5 | 22419 |
| current | recovery-valid | lalr/none | 0.130 | 1.311 | 3677488 | 7 | 5 | 15722 |
| current | recovery-valid | ielr/none | 0.133 | 1.334 | 3677248 | 7 | 5 | 15722 |
| current | recovery-valid | pslr/full | 0.218 | 1.298 | 3680352 | 7 | 5 | 20593 |
| current | recovery-malformed | lalr/none | 0.133 | 3.754 | 8958960 | 7 | 5 | 15722 |
| current | recovery-malformed | ielr/none | 0.134 | 3.898 | 8961664 | 7 | 5 | 15722 |
| current | recovery-malformed | pslr/full | 0.228 | 3.872 | 8961696 | 7 | 5 | 20593 |

| Version | Workload | LR | Fresh-process generation median ms | Generation allocation bytes | First parse median µs | First parse allocation bytes |
|---|---|---|---:|---:|---:|---:|
| main | ordinary | lalr | 0.676 | 236672 | 39.33 | 32496 |
| main | ordinary | ielr | 0.234 | 231632 | 42.04 | 31952 |
| main | overlap | lalr | 0.344 | 293360 | 16.50 | 6032 |
| main | overlap | ielr | 0.317 | 295344 | 16.58 | 4208 |
| main | recovery-valid | lalr | 0.181 | 233184 | 11.62 | 2064 |
| main | recovery-valid | ielr | 0.177 | 225328 | 9.67 | 2064 |
| main | recovery-malformed | lalr | 0.149 | 232080 | 16.58 | 3664 |
| main | recovery-malformed | ielr | 0.152 | 234208 | 14.42 | 3664 |
| current | ordinary | lalr | 0.491 | 242608 | 19.58 | 34688 |
| current | ordinary | ielr | 0.205 | 232384 | 18.88 | 37984 |
| current | ordinary | pslr | 0.278 | 537280 | 19.12 | 33520 |
| current | overlap | lalr | 0.288 | 351824 | 9.62 | 4528 |
| current | overlap | ielr | 0.267 | 369264 | 10.38 | 4528 |
| current | overlap | pslr | 0.500 | 946368 | 11.04 | 8656 |
| current | recovery-valid | lalr | 0.152 | 214256 | 8.88 | 2160 |
| current | recovery-valid | ielr | 0.157 | 246480 | 7.17 | 2032 |
| current | recovery-valid | pslr | 0.243 | 606688 | 8.96 | 2048 |
| current | recovery-malformed | lalr | 0.158 | 217712 | 11.88 | 7296 |
| current | recovery-malformed | ielr | 0.141 | 231744 | 14.75 | 7296 |
| current | recovery-malformed | pslr | 0.237 | 618912 | 15.83 | 7296 |
