# batch33 kid反侧补帧

审计见KID_WALK_AUDIT.md：库存左前/左交叉0帧，补生seq3左前v4、seq4左交叉v4/v5。seq1/2用batch32 v3，旧seq3/4 v3改标右前/右过渡备选勿按原名接入。残余：v4交叉不明显以v5为准待Codex逐帧验脚，主体高须bbox归一。只美术未拼装。

| name | size | subject_h | alpha_bbox | edge | raw_sha256 |
|---|---|---|---|---|---|
| batch33_kid_walkseq3_left_v4 | 1152x2048 | 1431 | [18, 328, 1123, 1758] | {'left': False, 'top': False, 'right': False, 'bottom': False} | d2ae36b7d9c82d12dced95d0a56db0578e926714be9de8ec712474b5563f0f25 |
| batch33_kid_walkseq4_leftcross_v4 | 1152x2048 | 1699 | [33, 199, 1040, 1897] | {'left': False, 'top': False, 'right': False, 'bottom': False} | b0a42284c3f123ad518a5a13e0fe6f4dadfdda13560daefbf6d6b1fa5d8578ca |
| batch33_kid_walkseq4_leftcross_v5 | 1152x2048 | 1591 | [0, 240, 1122, 1830] | {'left': True, 'top': False, 'right': False, 'bottom': False} | 53e1215c4fe737e723d1b635479be80596a3b8e6ef9d7bb84517fdc8d107c968 |
