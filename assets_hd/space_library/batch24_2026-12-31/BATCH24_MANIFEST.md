# batch24_2026-12-31 清单

敌人/Boss夸张搞笑反馈20张单图直出:8变种+street_boss/final_boss各hurt_comic(拍扁受击)/flyaway_comic(搞笑飞出旋转)。深灰底原图+透明版,全竖图朝左,正常比例非Q版。来源:生图空间2 re-xie-sang-shi-sheng-tu-kong-jian-2 id1-20(逐张space_id见下表)。

## 产物
- enemy/ 原图16张、boss/ 原图4张 WebP未量化(逐张解码校验;全竖图)
- transparent/enemy|boss/ 透明版20张(原尺寸RGBA,连通域抠深灰底#333+2px羽化,四角alpha=0)
- contact_batch24.jpg 接触表(4列x5行,逐格目检见下)
- queue.json / batch24_manifest.json / BATCH24_MANIFEST.md

## 锚点
hurt_comic脚底/图底中心朝左后仰;flyaway_comic腾空旋转身体中心锚点(center_x/center_y见files),头朝右上脚朝左下;透明版保留原尺寸勿裁切;拼装按alpha_bbox归一化尺度与锚点

## 目检
ids 1-20 space re-xie-sang-shi-sheng-tu-kong-jian-2
20张逐格目检:8变种+2Boss hurt_comic/flyaway_comic夸张搞笑到位(X眼吐舌/脸变形/专属笑点:红肚/喉囊/钢盔/大嘴尖鼻/长臂打结/披风盖脸/小头缩肩/围裙翻盖头/紫飞机头/白发糊脸,飞出旋转星星弧线),非一本正经,正常比例非Q版,朝左,bad=[] dup_hash=[]
残余:vampire_flyaway右贴边(bbox x至1151);spitter_hurt头顶黑色漩涡像帽子;armored整体偏橄榄军装;跨批服装不一致见manifest cross_batch_drift_pending_dot待Dot定版;脚底/中心锚点浮动Codex按bbox归一;真机未测未拼装未合main未发版

## 跨批服装不一致(待Dot定版)
- spitter:本批锁黑长外套+棕靴(batch16/18);batch15 walk/attack为棕破布赤脚,正典待Dot定版
- screamer:本批锁灰衫黑裤赤脚(batch16/18);batch15为白色长袍式,待Dot定版
- armored:本批锁橄榄军裤(batch16/18);batch15为棕破裤,待Dot定版
- giant:本批锁深色短裤无背心(batch16);batch15为棕长破裤+破背心,batch18肤色明显亮绿,待Dot定版
- butcher:本批锁深色衬衫+血围裙+大砍刀;batch15棕衫,batch16 death木勺替代+围裙近干净,待Dot定版
- street_boss:本批锁紫飞机头+黑皮长外套黑裤黑靴+金美元链+钉棒;batch15四张漂移紫外套紫裤紫运动鞋,batch18目检记紫色莫西干,待Dot定版
- vampire:本批锁黑西装红披风(batch12/15/16/18);batch4 hurt/death偏棕色外套,接续待Dot定版
- spitter喉囊位置:batch16 hurt喉囊被手捧在胸前如球,本批锁颌下喉囊,目检核对

## 待Codex/Dot验收
- Dot定版:夸张度是否够FC不正经/漂移/贴边/替代接受或单张重生;跨批服装正典见cross_batch_drift_pending_dot
- Codex拼装:hurt_comic/flyaway_comic引用接入,按alpha_bbox归一化尺度与脚底/身体中心锚点;贴边张注意裁切;青边光晕与封闭灰底残块游戏内检查
- 真机帧率/实机视觉未验

只美术不拼装不合main不发版;夸张反馈中间帧加密为后续批次

## 文件明细
|id|空间名|文件|尺寸|原图字节|透明字节|alpha%|bbox|脚底gap|中心|四角|edge_touch|原图sha256|透明sha256|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|1|batch24_bomber_hurt_comic|enemy/bomber_hurt_comic.webp|1152x2048|442450|319622|49.75|[76, 131, 1109, 1940]|107|592,1035|[0, 0, 0, 0]|-|42e30ad4f2328335…|bd119979762eb807…|
|2|batch24_bomber_flyaway_comic|enemy/bomber_flyaway_comic.webp|1152x2048|388268|295136|35.32|[24, 198, 1102, 1862]|185|563,1030|[0, 0, 0, 0]|-|c47d2b9714468abe…|87d62c931662e2cc…|
|3|batch24_spitter_hurt_comic|enemy/spitter_hurt_comic.webp|1152x2048|369760|279488|39.26|[64, 164, 1099, 1909]|138|581,1036|[0, 0, 0, 0]|-|2ee935b7b492078a…|9de6417356a7b71d…|
|4|batch24_spitter_flyaway_comic|enemy/spitter_flyaway_comic.webp|1152x2048|256450|199182|25.72|[36, 329, 1116, 1733]|314|576,1031|[0, 0, 0, 0]|-|81f3111c158ab499…|46517a0a9fc969ed…|
|5|batch24_armored_hurt_comic|enemy/armored_hurt_comic.webp|1152x2048|411844|311606|40.39|[45, 262, 1108, 1900]|147|576,1081|[0, 0, 0, 0]|-|795df7308023757d…|8bd2ef17a769ba62…|
|6|batch24_armored_flyaway_comic|enemy/armored_flyaway_comic.webp|1152x2048|329328|244332|30.07|[50, 288, 1100, 1795]|252|575,1041|[0, 0, 0, 0]|-|fc4dbb84f2adf3ea…|962a14e1736a4d25…|
|7|batch24_screamer_hurt_comic|enemy/screamer_hurt_comic.webp|1152x2048|331244|249148|34.6|[75, 159, 1072, 1933]|114|573,1046|[0, 0, 0, 0]|-|e1287ccc0c119dec…|e1fbacdddf7107c1…|
|8|batch24_screamer_flyaway_comic|enemy/screamer_flyaway_comic.webp|1152x2048|358922|300726|29.57|[41, 279, 1113, 1810]|237|577,1044|[0, 0, 0, 0]|-|9420172d2ef408e2…|e7b45fc3d11e2671…|
|9|batch24_leaper_hurt_comic|enemy/leaper_hurt_comic.webp|1152x2048|335016|251268|38.06|[56, 174, 1059, 1914]|133|557,1044|[0, 0, 0, 0]|-|1cc368c52e1a0c4d…|c1b2cc300fe1c7bc…|
|10|batch24_leaper_flyaway_comic|enemy/leaper_flyaway_comic.webp|1152x2048|277574|212970|21.16|[24, 355, 1124, 1576]|471|574,965|[0, 0, 0, 0]|-|54c172d221323aa8…|9ab819edc20c5b02…|
|11|batch24_vampire_hurt_comic|enemy/vampire_hurt_comic.webp|1152x2048|305678|224608|35.68|[73, 198, 1104, 1873]|174|588,1035|[0, 0, 0, 0]|-|8299055f58298c78…|43971ccb5facd143…|
|12|batch24_vampire_flyaway_comic|enemy/vampire_flyaway_comic.webp|1152x2048|308054|221878|29.92|[37, 35, 1151, 1902]|145|594,968|[0, 0, 0, 0]|right|571ae070a104d096…|1681efd814e1b09e…|
|13|batch24_giant_hurt_comic|enemy/giant_hurt_comic.webp|1152x2048|346206|268788|48.92|[41, 148, 1119, 1950]|97|580,1049|[0, 0, 0, 0]|-|a6105ff7d81087f7…|3e702175daddab30…|
|14|batch24_giant_flyaway_comic|enemy/giant_flyaway_comic.webp|1152x2048|368462|300842|32.53|[28, 222, 1121, 1794]|253|574,1008|[0, 0, 0, 0]|-|981cedfa77339b9d…|14c16995b4b8347e…|
|15|batch24_butcher_hurt_comic|enemy/butcher_hurt_comic.webp|1152x2048|366886|268714|35.35|[36, 243, 1122, 1867]|180|579,1055|[0, 0, 0, 0]|-|fa9b424d8978427b…|837a4e5ce5137fe3…|
|16|batch24_butcher_flyaway_comic|enemy/butcher_flyaway_comic.webp|1152x2048|383214|293494|34.08|[52, 191, 1122, 1847]|200|587,1019|[0, 0, 0, 0]|-|cd5cc95d6ebcb464…|a19c7ea3917a1154…|
|17|batch24_street_boss_hurt_comic|boss/street_boss_hurt_comic.webp|1152x2048|365750|269596|38.43|[18, 246, 1119, 1843]|204|568,1044|[0, 0, 0, 0]|-|dd659da6359169ed…|845481821959ed93…|
|18|batch24_street_boss_flyaway_comic|boss/street_boss_flyaway_comic.webp|1152x2048|366946|299122|28.33|[40, 316, 1120, 1729]|318|580,1022|[0, 0, 0, 0]|-|51e01e6e6ff27f10…|2ef159829afd837e…|
|19|batch24_final_boss_hurt_comic|boss/final_boss_hurt_comic.webp|1152x2048|407614|318078|35.39|[33, 196, 1123, 1889]|158|578,1042|[0, 0, 0, 0]|-|a38068c55b4f4c29…|68d9a03292e64ade…|
|20|batch24_final_boss_flyaway_comic|boss/final_boss_flyaway_comic.webp|1152x2048|324022|250296|26.11|[40, 275, 1138, 1750]|297|589,1012|[0, 0, 0, 0]|-|1bc914647a774de8…|504187c4e283dbec…|
