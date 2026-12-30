# batch15_2026-12-31 清单

敌人/Boss高清重生24张单图直出(替代batch12网格切分低清版):enemy 8变种各walk/attack 16张 + street_boss/final_boss各walk/attack/hurt/death 8张。深灰底原图+透明版,朝左(death头朝左横躺),正常比例非Q版。来源:生图空间 id606-629。

## 产物
- enemy/ 原图16张、boss/ 原图8张 WebP未量化(逐张解码校验;竖图1152x2048,death横图2048x1152)
- transparent/enemy|boss/ 透明版24张(原尺寸RGBA,连通域抠深灰底+2px羽化,四角alpha=0,异常0;贴边见目检)
- contact_batch15.jpg 接触表(4列x6行,已逐格目检)
- queue.json / batch15_manifest.json / BATCH15_MANIFEST.md

## 锚点
脚底/图底中心(death身体沿图底中心横躺,头朝左);透明版保留原尺寸勿裁切;实测bbox底边浮动见visual_qa,拼装按bbox归一化

## 与batch4 hurt/death合齐
enemy每变种与batch4_2026-12-28/zombie/已有hurt+death(8变种16张)合齐为walk/attack/hurt/death四姿势,其中walk/attack为本批高清单图版;boss hurt/death本批一并高清重生,不依赖batch12切分版。注意vampire以batch12红披风黑西装为锁定形象,batch4 hurt/death偏棕色外套,接续一致性待Dot定版

## 目检
逐格目检(contact_batch15.jpg,4列x6行,队列序):24张全部朝左(death头朝左横躺)、正常比例非Q版、无坏图、标志物基本对版(bomber红裂纹大肚/spitter绿喉囊/armored铆钉钢盔胸甲/screamer大嘴+音波环/leaper长臂长爪/vampire黑发尖耳红披风黑西装/giant巨肌/butcher血围裙大砍刀/street_boss紫飞机头金美元链钉棒/final_boss白长发黑红金甲红披风爪甲)。残余如实记:①贴边:bomber_attack/leaper_attack(速度弧)/vampire_walk(披风)/final_boss_walk(披风)alpha_bbox x_max=1151贴右缘,final_boss_attack左右双贴(0..1151,红色斩击弧疑似被裁);其余四边不贴边。②形象漂移:spitter_walk黑长外套变棕色破布、无靴赤脚、喉囊过大遮下巴且头上仰(attack版喉囊较小);screamer两张灰衫黑裤变白色长袍式;armored裤变棕色破裤(非橄榄军裤);giant深色短裤变棕色长破裤、walk多破背心;butcher_attack砍刀单手举(非双手)、围裙偏小;vampire_attack带绿色火花特效非纯爪击;street_boss四张黑皮长外套全漂移成紫色外套+紫裤+紫运动鞋(非黑裤黑靴),hurt钉棒掉落在地(非手中下垂)、无星星环绕,death身体在画面中部偏下未贴图底锚线;final_boss_attack红色能量球/斩击弧、hurt单膝跪地头后仰。③尺度/锚点不一致:leaper_attack主体明显偏小(alpha覆盖17.2% vs walk41.0%),两张death主体在横图内偏小;各张alpha_bbox底边y在1614-2001间浮动(leaper_attack腾空为设计),脚底并非统一贴图底,Codex拼装须按bbox归一化锚点。④抠图残余:多张带青色描边光晕(giant/leaper/screamer/armored明显,系原图轮廓光+羽化保留);leaper_walk两腿间、street_boss_hurt两腿间有封闭深灰底残块(连通域抠图只删与边缘连通背景)。待Dot定版:接受/单张重生,尤其street_boss紫装与spitter_walk。

## 待Codex/Dot验收
- Dot定版:street_boss紫装/spitter_walk/screamer白袍等漂移接受或单张重生;vampire与batch4 hurt/death形象接续
- Codex拼装:切换敌人/Boss引用自batch12切分版到本批高清版(旧版保留不删);按alpha_bbox归一化尺度与脚底锚点(leaper_attack/death偏小);贴边5张注意裁切;青边光晕与封闭灰底残块游戏内检查
- 真机帧率/实机视觉未验;敌人中间帧加密未做

## 盘点剩余量
盘点(落地盘点-2026-12-31)敌人/Boss项:24张高清重生本批已交付,加密仍差约200-400张(walk/attack等中间帧,每敌人完整约9动作多帧);热血完整能玩总差约600-900张、终版几百真帧差约1500-1900张,本批只清高清重生24张这一项

只美术不拼装不合main不发版;中间帧加密为后续批次

## 文件明细
|文件|尺寸|原图字节|透明字节|alpha%|bbox|四角|edge_touch|原图sha256|透明sha256|
|---|---|---|---|---|---|---|---|---|---|
|enemy/bomber_walk.webp|1152x2048|300982|214446|42.13|[69, 142, 1094, 1911]|[0, 0, 0, 0]|-|faf8f038d51bea0b…|2b1d1fe5de3c4ac9…|
|enemy/bomber_attack.webp|1152x2048|429874|287638|47.35|[41, 204, 1151, 1887]|[0, 0, 0, 0]|right|55460177a4126de9…|f57f917167d0c9b2…|
|enemy/spitter_walk.webp|1152x2048|300346|210704|30.17|[257, 91, 907, 1967]|[0, 0, 0, 0]|-|0d77fa3aaf9de85f…|2c12b702695b72c3…|
|enemy/spitter_attack.webp|1152x2048|297272|216896|32.95|[31, 182, 1129, 1921]|[0, 0, 0, 0]|-|82d5e5cecf47ba6a…|fe67b1b0187de55a…|
|enemy/armored_walk.webp|1152x2048|378242|248234|43.55|[74, 159, 1097, 1906]|[0, 0, 0, 0]|-|0faac2c2776caca4…|e75eb9b56cf03cf0…|
|enemy/armored_attack.webp|1152x2048|345816|238072|35.62|[16, 416, 1135, 1750]|[0, 0, 0, 0]|-|e9e208827d3984c0…|8904e46ee2b6420f…|
|enemy/screamer_walk.webp|1152x2048|378492|268942|37.5|[134, 94, 1099, 1951]|[0, 0, 0, 0]|-|5088667a671d2d43…|d2323b30fb1714b1…|
|enemy/screamer_attack.webp|1152x2048|310892|229778|33.93|[54, 213, 1092, 1922]|[0, 0, 0, 0]|-|8f05b4ca5350433e…|b56882498fec0e1d…|
|enemy/leaper_walk.webp|1152x2048|347960|244790|40.96|[35, 343, 1131, 1763]|[0, 0, 0, 0]|-|53cc8a0ec19200a5…|922121b3dafe79a9…|
|enemy/leaper_attack.webp|1152x2048|228212|162992|17.23|[14, 462, 1151, 1614]|[0, 0, 0, 0]|right|ebf5694b5a35f806…|c2832837ca406521…|
|enemy/vampire_walk.webp|1152x2048|229018|168866|32.32|[69, 252, 1151, 1842]|[0, 0, 0, 0]|right|ef24d8f6900bbead…|74e5e4a70892fc6f…|
|enemy/vampire_attack.webp|1152x2048|256050|184148|33.25|[18, 440, 1134, 1693]|[0, 0, 0, 0]|-|07ed057cc4ef0922…|74aacf567d6e38c6…|
|enemy/giant_walk.webp|1152x2048|415138|287594|55.09|[13, 186, 1135, 1905]|[0, 0, 0, 0]|-|9b37ae8a5e1b1c28…|629d97a7b4aab073…|
|enemy/giant_attack.webp|1152x2048|282414|199064|43.44|[47, 47, 1114, 2001]|[0, 0, 0, 0]|-|563a577b4351fd7f…|481e6f221e0e3b30…|
|enemy/butcher_walk.webp|1152x2048|371454|259120|45.64|[29, 181, 1112, 1893]|[0, 0, 0, 0]|-|155f40655d7b0c72…|760f53e8d4067e19…|
|enemy/butcher_attack.webp|1152x2048|356748|256968|38.01|[25, 170, 1135, 1908]|[0, 0, 0, 0]|-|604143468cdda12a…|c646d050c8fb1ca7…|
|boss/street_boss_walk.webp|1152x2048|353260|241264|37.43|[85, 95, 1093, 1951]|[0, 0, 0, 0]|-|94c0773f027e28aa…|515fc768d0155a9c…|
|boss/street_boss_attack.webp|1152x2048|351710|264542|31.74|[20, 180, 1125, 1855]|[0, 0, 0, 0]|-|e13b76b45955dc0f…|c009df8ff84f7258…|
|boss/street_boss_hurt.webp|1152x2048|353186|255660|41.8|[9, 201, 1141, 1900]|[0, 0, 0, 0]|-|c2bdc3a8f303a18c…|4fb762513758370e…|
|boss/street_boss_death.webp|2048x1152|398280|201510|31.61|[29, 301, 1957, 993]|[0, 0, 0, 0]|-|6b78d41de11591f8…|e3e1a8500fa1a402…|
|boss/final_boss_walk.webp|1152x2048|426452|308816|41.1|[48, 206, 1151, 1878]|[0, 0, 0, 0]|right|227b57c8f8c09351…|26352256c389869b…|
|boss/final_boss_attack.webp|1152x2048|360166|251788|30.87|[0, 453, 1151, 1647]|[0, 0, 0, 0]|left,right|52c7b4ae8fbcdd7c…|eee05b8e50051dad…|
|boss/final_boss_hurt.webp|1152x2048|421360|308852|40.26|[19, 281, 1132, 1775]|[0, 0, 0, 0]|-|715534e849ce3911…|5f625f4500d98063…|
|boss/final_boss_death.webp|2048x1152|348998|253462|38.98|[44, 163, 2012, 1008]|[0, 0, 0, 0]|-|95dad8395079de30…|52cc0347409023ee…|
