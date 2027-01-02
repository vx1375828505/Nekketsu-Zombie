# batch16_2026-12-31 清单

敌人hurt/death高清重生16张单图直出(替代batch4 hurt/death):enemy 8变种各hurt/death,与batch15 walk/attack合齐四姿势。深灰底原图+透明版,hurt朝左、death头朝左横躺(例外见目检),正常比例非Q版。来源:生图空间 id630-645。butcher_death/vampire_death为放宽措辞重生(木勺替代砍刀/无血措辞)。

## 产物
- enemy/ 原图16张 WebP未量化(逐张解码校验;hurt竖图1152x2048,death横图2048x1152)
- transparent/enemy/ 透明版16张(原尺寸RGBA,连通域抠深灰底#333+2px羽化,四角alpha=0,异常0;贴边见目检)
- contact_batch16.jpg 接触表(4列x4行,已逐格目检并与batch15对照)
- queue.json / batch16_manifest.json / BATCH16_MANIFEST.md

## 锚点
hurt脚底/图底中心、death身体沿图底中心横躺头朝左(实测例外见visual_qa);透明版保留原尺寸勿裁切;拼装按bbox归一化

## 替代说明
butcher_death:大砍刀→木勺、围裙无血污(放宽措辞重生);vampire_death:无血措辞重生,形象对版

## 目检
逐格目检(contact_batch16.jpg,4列x4行,队列序)并与batch15 contact对照:16张正常比例非Q版、无坏图、hurt均朝左后仰、标志物对版(bomber红裂纹大肚+棕破布赤脚/spitter黑长外套+棕靴+绿喉囊/armored铆钉钢盔胸甲+橄榄军裤/screamer大嘴鼓腮掐喉+灰衫黑裤赤脚/leaper长臂长爪+棕短裤狂发/vampire黑发尖耳獠牙黑西装红披风/giant巨肌小头深色短裤无背心/butcher白围裙)。残余如实记:①替代:substitution——butcher_death/vampire_death为放宽措辞重生版:butcher_death大砍刀被木勺替代(掉在手边)、围裙近乎干净白(无血污措辞),且姿势偏坐地摊开非完全平躺;vampire_death无血措辞、红披风摊开如毯、螺旋眼吐舌,形象本身对版。②朝向:leaper_death头朝右(狂发在右、脚在左)、giant_death头在右下脚在左上斜躺,两张不满足death头朝左;其余6张death头朝左。③贴边:armored_hurt alpha_bbox x_max=1151贴右缘;leaper_death y_max=1151贴底边且y_min=5近顶边;其余不贴边。④与batch15接续漂移:batch16按文字锁定形象,反而修正batch15漂移——spitter黑长外套+棕靴(batch15 walk/attack棕破布赤脚)、screamer灰衫黑裤(batch15白袍式)、armored橄榄军裤(batch15棕破裤)、giant深色短裤无背心(batch15棕长破裤+破背心)、butcher深色衬衫(batch15棕衫);即walk/attack与hurt/death跨批服装不连续,哪套为正典待Dot定版,可能需重生batch15对应walk/attack或接受。另spitter_hurt绿喉囊被手捧在胸前如球、非颌下喉囊位置;butcher_hurt砍刀在手下垂对版。⑤尺度/锚点:hurt bbox底边y在1797-1942浮动;death中spitter/screamer/vampire主体偏小(alpha 23.2%/26.4%/28.9%,身体在横图上中部未贴图底锚线),Codex拼装须按bbox归一化尺度与脚底/身体锚点。⑥抠图残余:leaper_death青色描边光晕明显、vampire/spitter带绿青轮廓光;leaper_death肢体间、butcher_hurt手臂与围裙间有封闭深灰底残块(连通域只删边缘连通背景)。待Dot定版:leaper/giant death头向、butcher木勺、跨批服装正典。

## 待Codex/Dot验收
- Dot定版:leaper_death/giant_death头朝右、butcher_death木勺替代、跨批服装正典(batch16文字锁定 vs batch15 walk/attack实际图)接受或单张重生
- Codex拼装:敌人hurt/death引用切换自batch4到本批高清版(旧版保留不删),与batch15 walk/attack合齐四姿势;按alpha_bbox归一化尺度与锚点(death偏小3张);贴边2张注意裁切;青边光晕与封闭灰底残块游戏内检查
- 真机帧率/实机视觉未验;敌人中间帧加密未做

## 盘点剩余量
敌人8变种walk/attack(batch15)+hurt/death(本批)四姿势高清版合齐;加密中间帧仍差约200-400张,热血完整能玩总差约600-900张、终版几百真帧差约1500-1900张(盘点口径),本批只清hurt/death高清重生16张

只美术不拼装不合main不发版;中间帧加密为后续批次

## 文件明细
|文件|尺寸|原图字节|透明字节|alpha%|bbox|四角|edge_touch|原图sha256|透明sha256|
|---|---|---|---|---|---|---|---|---|---|
|enemy/bomber_hurt.webp|1152x2048|355534|249510|40.28|[147, 122, 1046, 1942]|[0, 0, 0, 0]|-|4f4eec799de8a458…|93f5e296ff25bfe8…|
|enemy/bomber_death.webp|2048x1152|343754|235748|38.21|[37, 215, 2020, 1101]|[0, 0, 0, 0]|-|6af41e3f06c7cb4d…|a24d458f77924353…|
|enemy/spitter_hurt.webp|1152x2048|366592|264612|43.47|[34, 263, 1133, 1797]|[0, 0, 0, 0]|-|1edb0d60c87cf47d…|73409e2bfc8ca7dc…|
|enemy/spitter_death.webp|2048x1152|309988|147250|23.21|[117, 431, 1970, 1045]|[0, 0, 0, 0]|-|2129dd95a590508f…|d55ee2eb4a0c86f2…|
|enemy/armored_hurt.webp|1152x2048|368172|251512|40.67|[35, 224, 1151, 1846]|[0, 0, 0, 0]|right|c4ad7531bbe4c6b5…|13c36518d6b3e382…|
|enemy/armored_death.webp|2048x1152|375144|245208|45.77|[35, 63, 2013, 1106]|[0, 0, 0, 0]|-|20a0dfaedc4e27cb…|6f021784a8b7bef4…|
|enemy/screamer_hurt.webp|1152x2048|300142|205202|36.41|[109, 113, 1011, 1940]|[0, 0, 0, 0]|-|0d922dee38f213f5…|ea0c225c4dfd8630…|
|enemy/screamer_death.webp|2048x1152|327984|180092|26.44|[35, 272, 1999, 1078]|[0, 0, 0, 0]|-|3e47b51891246a1c…|272a3e19f306db1f…|
|enemy/leaper_hurt.webp|1152x2048|327102|239704|33.59|[70, 182, 1085, 1874]|[0, 0, 0, 0]|-|8da84e0504786218…|7db4a19ba4b14477…|
|enemy/leaper_death.webp|2048x1152|348208|253458|38.98|[28, 5, 2036, 1151]|[0, 0, 0, 0]|bottom|0fdde11b65b73bea…|08f8ec12cb7e75d4…|
|enemy/vampire_hurt.webp|1152x2048|337622|241174|38.76|[73, 264, 1129, 1824]|[0, 0, 0, 0]|-|a1ae5980e7280395…|f7afaf1d4794263c…|
|enemy/vampire_death.webp|2048x1152|283690|137126|28.92|[52, 401, 2004, 1057]|[0, 0, 0, 0]|-|92549ce7e0aba522…|4377421992b845ff…|
|enemy/giant_hurt.webp|1152x2048|334218|229344|42.61|[109, 274, 1065, 1846]|[0, 0, 0, 0]|-|5a1a6c48e96b2795…|46d142c4541a9220…|
|enemy/giant_death.webp|2048x1152|310470|210780|35.99|[8, 207, 1997, 1107]|[0, 0, 0, 0]|-|b851558e8723eecd…|d057f80ac60b8442…|
|enemy/butcher_hurt.webp|1152x2048|360590|250896|46.97|[54, 213, 1097, 1885]|[0, 0, 0, 0]|-|d8e6f678990fb185…|edcea999e1ed272a…|
|enemy/butcher_death.webp|2048x1152|273036|190466|39.1|[20, 102, 1912, 1066]|[0, 0, 0, 0]|-|a95f3456e9d7b4b5…|5b98335723c624f8…|
