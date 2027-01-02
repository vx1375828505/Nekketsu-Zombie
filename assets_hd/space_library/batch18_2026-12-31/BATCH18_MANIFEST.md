# batch18_2026-12-31 清单

敌人/Boss加密20张单图直出:8变种+street_boss/final_boss各run/knockdown。深灰底原图+透明版,run朝左、knockdown头朝左横躺,正常比例非Q版。来源:生图空间 id646-665(646=bomber_run … 665=final_boss_knockdown,逐张space_id见下表)。

## 产物
- enemy/ 原图16张、boss/ 原图4张 WebP未量化(逐张解码校验;run竖图、knockdown横图)
- transparent/enemy|boss/ 透明版20张(原尺寸RGBA,连通域抠深灰底#333+2px羽化,四角alpha=0)
- contact_batch18.jpg 接触表(4列x5行,逐格目检见下)
- queue.json / batch18_manifest.json / BATCH18_MANIFEST.md

## 锚点
run脚底/图底中心朝左;knockdown身体沿图底中心横躺头朝左;透明版保留原尺寸勿裁切;拼装按alpha_bbox归一化(foot_gap_px/subject_h见files)

## 目检
逐格目检(contact_batch18.jpg,4列x5行,队列序=id646-665)20张:正常比例非Q版、无坏图、bad=[]/dup_hash=[]、四角alpha=0;run10张均朝左(或左前),knockdown10张均头朝左横躺,满足锚点方向。标志物对版:bomber红裂纹大肚+吐舌/spitter绿喉囊+黑长外套+棕靴/armored钢盔铆钉甲+橄榄军裤/screamer大嘴+灰衫黑裤赤脚+声波纹/leaper长臂长爪+棕短裤狂发/vampire尖耳黑西装红披风/giant巨肌小头深色短裤/butcher白围裙带血污+大砍刀(run举刀、knockdown刀落手边,本批无木勺替代)/final_boss白长发金红重甲红披风。残余如实记:①贴右缘(alpha_bbox x_max=1151):bomber_run/screamer_run/vampire_run/final_boss_run(速度线/披风/爪尖),拼装注意裁切,其余不贴边。②尺度/锚点浮动:run foot_gap 181-533px、subject_h 902-1675px(leaper_run四肢着地式俯冲、主体最小且悬空;giant/final_boss/spitter/street_boss run主体偏小偏高),knockdown foot_gap 18-237px(giant_knockdown近图底),Codex须按alpha_bbox归一化尺度与脚底/身体锚点,勿按原图等比直贴。③漂移/待Dot定版:giant肤色明显亮绿、与其余敌人及batch15/16色调不一致;street_boss紫色莫西干发+钉棒+金链(黑长外套黑裤黑靴对版),发色/武器与batch15正典是否一致待对照定版;screamer_run双臂高举更像跳跃尖叫、final_boss_run更像蓄势站姿,跑动步态弱于其余8张。④抠图:多张带青绿描边光晕(armored/screamer_knockdown/leaper/street_boss_knockdown较明显),接触表尺度未见大块封闭灰底残块,vampire_knockdown红披风摊开如毯;游戏内查光晕。真机帧率/实机视觉未验。

## 待Codex/Dot验收
- Dot定版:目检漂移/贴边/替代接受或单张重生
- Codex拼装:run/knockdown引用接入,按alpha_bbox归一化尺度与脚底锚点;贴边张注意裁切;青边光晕与封闭灰底残块游戏内检查
- 真机帧率/实机视觉未验;敌人中间帧加密仍未做完

## 盘点剩余量
敌人/Boss加密仍差约200-400张口径(batch15/16盘点),本批只清run+knockdown 20张;热血完整能玩总差约600-900张、终版几百真帧差约1500-1900张(盘点口径)

只本地stage不上传分支不拼装不合main不发版;中间帧加密为后续批次

## 文件明细
|id|空间名|文件|尺寸|原图字节|透明字节|alpha%|bbox|脚底gap|四角|edge_touch|原图sha256|透明sha256|
|---|---|---|---|---|---|---|---|---|---|---|---|---|
|646|batch18_bomber_run|enemy/bomber_run.webp|1152x2048|335520|233678|34.47|[20, 318, 1151, 1757]|290|[0, 0, 0, 0]|right|242de6f8b1826509…|accbd037ea936c44…|
|647|batch18_bomber_knockdown|enemy/bomber_knockdown.webp|2048x1152|343510|241192|39.23|[49, 87, 1975, 1035]|116|[0, 0, 0, 0]|-|ee316b602ffe1de8…|355826eaf2412cc0…|
|648|batch18_spitter_run|enemy/spitter_run.webp|1152x2048|227198|159976|22.47|[34, 462, 1117, 1625]|422|[0, 0, 0, 0]|-|f9152c9bff89eb0a…|289d002264b422db…|
|649|batch18_spitter_knockdown|enemy/spitter_knockdown.webp|2048x1152|357238|173242|32.07|[47, 304, 1983, 914]|237|[0, 0, 0, 0]|-|b2b69c41b3238b54…|1858041f91a64bc7…|
|650|batch18_armored_run|enemy/armored_run.webp|1152x2048|355044|230046|36.08|[11, 290, 1131, 1788]|259|[0, 0, 0, 0]|-|395e6dc5cb6531a9…|5f8f78b11f4a2afd…|
|651|batch18_armored_knockdown|enemy/armored_knockdown.webp|2048x1152|398974|274408|42.93|[106, 82, 1944, 1067]|84|[0, 0, 0, 0]|-|2fec5496adb21d3e…|65f7da9d14f04313…|
|652|batch18_screamer_run|enemy/screamer_run.webp|1152x2048|302964|246040|25.91|[43, 192, 1151, 1866]|181|[0, 0, 0, 0]|right|61b5255c525c20dc…|d8c9b56d6f77431f…|
|653|batch18_screamer_knockdown|enemy/screamer_knockdown.webp|2048x1152|254134|163522|28.19|[43, 241, 1979, 1047]|104|[0, 0, 0, 0]|-|3b588662e65aed28…|32d79ac75b8bf787…|
|654|batch18_leaper_run|enemy/leaper_run.webp|1152x2048|322792|163812|16.83|[18, 613, 1123, 1514]|533|[0, 0, 0, 0]|-|5e9dc97cf679ecc8…|83c6c863586939ab…|
|655|batch18_leaper_knockdown|enemy/leaper_knockdown.webp|2048x1152|286616|194178|23.91|[71, 52, 1879, 1001]|150|[0, 0, 0, 0]|-|2b0311b97714fc4e…|33b880a8a08006c9…|
|656|batch18_vampire_run|enemy/vampire_run.webp|1152x2048|208088|147778|24.72|[36, 393, 1151, 1678]|369|[0, 0, 0, 0]|right|1f2e74e3f0428c7e…|829094e11f82e901…|
|657|batch18_vampire_knockdown|enemy/vampire_knockdown.webp|2048x1152|359226|174608|38.27|[28, 309, 2003, 1049]|102|[0, 0, 0, 0]|-|63a71e30274faa18…|ce71a5e312908fd4…|
|658|batch18_giant_run|enemy/giant_run.webp|1152x2048|349658|161280|24.24|[15, 548, 1126, 1600]|447|[0, 0, 0, 0]|-|6c2695eaee3b9dbc…|d19d8d959e8b8e4e…|
|659|batch18_giant_knockdown|enemy/giant_knockdown.webp|2048x1152|377140|266756|41.83|[29, 19, 2016, 1133]|18|[0, 0, 0, 0]|-|ca4e5b5935552cd4…|4927b6682bc8d1e1…|
|660|batch18_butcher_run|enemy/butcher_run.webp|1152x2048|336804|228574|39.2|[24, 190, 1135, 1847]|200|[0, 0, 0, 0]|-|d58fbef13d830ac1…|2c0377b03778a623…|
|661|batch18_butcher_knockdown|enemy/butcher_knockdown.webp|2048x1152|271814|192774|38.69|[60, 164, 1987, 1045]|106|[0, 0, 0, 0]|-|16ed6895269cc98b…|09277d8b30fdea15…|
|662|batch18_street_boss_run|boss/street_boss_run.webp|1152x2048|267660|189892|22.88|[33, 466, 1130, 1614]|433|[0, 0, 0, 0]|-|db78d6110b8f064b…|c7fdd808ad511b4f…|
|663|batch18_street_boss_knockdown|boss/street_boss_knockdown.webp|2048x1152|389984|277662|38.78|[146, 186, 1905, 1058]|93|[0, 0, 0, 0]|-|53ac808548bd328c…|a448898a57204541…|
|664|batch18_final_boss_run|boss/final_boss_run.webp|1152x2048|382190|207302|24.81|[13, 507, 1151, 1562]|485|[0, 0, 0, 0]|right|15bc411c855aeb1c…|9adb338e49542934…|
|665|batch18_final_boss_knockdown|boss/final_boss_knockdown.webp|2048x1152|463044|340470|46.8|[34, 116, 1985, 1103]|48|[0, 0, 0, 0]|-|59bf9b4f15320854…|c30b01f59362f6c7…|
