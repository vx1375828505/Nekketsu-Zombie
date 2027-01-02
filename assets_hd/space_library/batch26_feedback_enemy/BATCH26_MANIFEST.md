# batch26_feedback_enemy 清单

普通丧尸+bomber反馈6相位连续链12张:fb1中弹僵直破功→fb2连中抖→fb3击飞翻滚→fb4横拍拍扁→fb5倒地抬头→fb6吸血爬起得意,搞笑表情。深灰底原图+透明版,全竖图朝左,正常比例非Q版。来源:热血生图空间2 re-xie-sang-shi-sheng-tu-kong-jian-1 id23-34。

## 产物
- enemy/ 原图12张WebP未量化
- transparent/enemy/ 透明版12张(原尺寸RGBA,连通域抠深灰#333+2px羽化,四角alpha=0)
- contact_batch26.jpg(6列x2行,一人一条链)
- queue.json/batch26_manifest.json/BATCH26_MANIFEST.md

## 锚点
fb1/fb2/fb4/fb6脚底/图底中心;fb3腾空身体中心(center_x/center_y);fb5倒地身体中心头左端抬起;透明版原尺寸勿裁切;按alpha_bbox归一化,顺序fb1->fb6

## 目检
ids 23-34 space re-xie-sang-shi-sheng-tu-kong-jian-1 热血生图空间2
12张逐格目检(contact 6列x2行,一人一条链fb1->fb6):
ordinary链:fb1僵直眼凸小O嘴胸口冲击星头发竖起/fb2螺旋眼长舌如旗振动线/fb3腾空X眼吐舌星星运动弧四肢风车/fb4横拍成宽扁饼X眼长舌挤出/fb5倒地头左端抬起螺旋眼吐舌星星腿翘起/fb6半起身撑地握拳得意坏笑脸颊鼓包爱心闪光。绿皮乱发破灰褐衫破棕裤赤脚一致,朝左,正常比例非Q版,搞笑不正经到位,链连续性成立。
bomber链:fb1眼凸小O嘴红肚冲击星凹陷/fb2红螺旋眼吐舌双手拍红肚振动/fb3绕红肚翻滚X眼吐舌星星蓝弧/fb4红肚拍成宽扁红饼脸探出长舌/fb5螺旋眼吐舌星星/fb6半起身撑地握拳坏笑红肚恢复圆亮爱心。绿皮红裂纹大肚棕破背心裤赤脚一致,正常比例非Q版。
抠图:透明版四角alpha=0,bad=[] dup_hash=[],棋盘格上无深灰残块;轮廓带青/橙描边为原图风格,游戏内查青边。
残余/residuals:
1) bomber_fb5_down_headlift相位偏差最大:未仰面倒地,呈后仰站立/跌坐姿,红肚未朝天、头未在肚旁抬起,更像fb2/fb3中间相位,建议Dot判是否重生该单张。
2) 贴边裁切:bomber_fb1双臂伸出左右边缘手被裁(edge L+R);bomber_fb4左右贴边手脚出框(edge L+R)且头脸朝右吐舌与朝左设定相反;bomber_fb5左手贴边(edge L);ordinary_fb4左贴边(edge L,速度线/舌尖)。其余8张无贴边。
3) ordinary_fb4身下橙色椭圆盘像盘子/地毯,非预期拍扁残影,Codex接入需确认是否保留;ordinary_fb5主体明显小于同链其余相位,按bbox归一。
4) fb6两角色脸偏拟人帅气(ordinary/bomber坏笑脸与fb1-fb5丧尸脸有漂移),发型亦变整齐,待Dot定版;bomber fb4/fb5红肚体积/形状变化大(fb5肚明显缩小)。
5) fb4/fb5锚点非脚底:ordinary_fb4 foot_gap816/fb5 gap571,bomber_fb4 gap422/fb5 gap288,Codex按alpha_bbox/身体中心归一,勿按脚底对齐;fb3腾空用center。
真机未测,未拼装,未合main,未发版,不board_done。

## 跨批衔接(待Dot)
- ordinary锁绿皮乱发破灰褐衫破棕裤赤脚驼背(batch22/batch1),与batch22反馈图同链衔接待核对
- bomber锁红裂纹大肚棕破背心裤赤脚(batch24);fb4肚拍扁/fb5肚朝天为夸张变形,fb6恢复圆肚,待Dot定版

## 待Codex/Dot
- Dot定版:搞笑度/链连续性/漂移/贴边
- Codex拼装:6相位顺序锚点接入,alpha_bbox归一化,青边/灰底残块游戏内检查
- 真机未验

只美术不拼装不合main不发版

## 文件明细
|id|空间名|相位|文件|尺寸|原图字节|透明字节|alpha%|bbox|脚底gap|中心|四角|edge|原图sha256|透明sha256|
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
|23|batch26_ordinary_fb1_hit_stagger|fb1_hit_stagger 中弹僵直破功|enemy/ordinary_fb1_hit_stagger.webp|1152x2048|253452|178544|34.65|[68, 82, 1035, 1957]|90|551,1019|[0, 0, 0, 0]|-|e8d2ec1a137acf15…|46311ea7f0907f9e…|
|24|batch26_ordinary_fb2_multi_shake|fb2_multi_shake 连中抖|enemy/ordinary_fb2_multi_shake.webp|1152x2048|351608|266340|45.17|[18, 137, 1136, 1940]|107|577,1038|[0, 0, 0, 0]|-|76cd49222c87813a…|a011ebf3a6391518…|
|25|batch26_ordinary_fb3_fly_tumble|fb3_fly_tumble 击飞翻滚|enemy/ordinary_fb3_fly_tumble.webp|1152x2048|348002|285584|30.2|[48, 201, 1127, 1870]|177|587,1035|[0, 0, 0, 0]|-|585c2d8c20d61d9d…|ae05439b3569a41f…|
|26|batch26_ordinary_fb4_slap_flat|fb4_slap_flat 横拍拍扁|enemy/ordinary_fb4_slap_flat.webp|1152x2048|194632|86972|12.46|[0, 827, 1146, 1231]|816|573,1029|[0, 0, 0, 0]|left|c636248343e34556…|0b9488eae5d13ee0…|
|27|batch26_ordinary_fb5_down_headlift|fb5_down_headlift 倒地抬头|enemy/ordinary_fb5_down_headlift.webp|1152x2048|238676|122586|15.18|[19, 794, 1129, 1476]|571|574,1135|[0, 0, 0, 0]|-|b8f9bbbdfcadbf86…|08be0771d17d58a1…|
|28|batch26_ordinary_fb6_drain_getup|fb6_drain_getup 吸血爬起得意|enemy/ordinary_fb6_drain_getup.webp|1152x2048|350166|240302|43.45|[72, 119, 1077, 1904]|143|574,1011|[0, 0, 0, 0]|-|061cfbcc2e2ba25f…|86c67f3126986f38…|
|29|batch26_bomber_fb1_hit_stagger|fb1_hit_stagger 中弹僵直破功|enemy/bomber_fb1_hit_stagger.webp|1152x2048|317470|217070|47.47|[0, 129, 1151, 1922]|125|575,1025|[0, 0, 0, 0]|left,right|eac3ef2777ff66dc…|051bb0ede5c8a827…|
|30|batch26_bomber_fb2_multi_shake|fb2_multi_shake 连中抖|enemy/bomber_fb2_multi_shake.webp|1152x2048|422864|308096|44.32|[48, 188, 1134, 1893]|154|591,1040|[0, 0, 0, 0]|-|97dd5784726f59ad…|d4e8edee1f080413…|
|31|batch26_bomber_fb3_fly_tumble|fb3_fly_tumble 击飞翻滚|enemy/bomber_fb3_fly_tumble.webp|1152x2048|425438|316828|42.47|[47, 216, 1119, 1842]|205|583,1029|[0, 0, 0, 0]|-|631fdb0721f96497…|e24e4ee7cf34832b…|
|32|batch26_bomber_fb4_slap_flat|fb4_slap_flat 横拍拍扁|enemy/bomber_fb4_slap_flat.webp|1152x2048|305040|153258|32.24|[0, 617, 1151, 1625]|422|575,1121|[0, 0, 0, 0]|left,right|5206e0e039c212f6…|48a04fba17cdc4b5…|
|33|batch26_bomber_fb5_down_headlift|fb5_down_headlift 倒地抬头|enemy/bomber_fb5_down_headlift.webp|1152x2048|269884|185462|27.51|[0, 396, 1149, 1759]|288|574,1077|[0, 0, 0, 0]|left|ed50e0257ae37122…|e04cae26c4e85353…|
|34|batch26_bomber_fb6_drain_getup|fb6_drain_getup 吸血爬起得意|enemy/bomber_fb6_drain_getup.webp|1152x2048|408728|282734|50.93|[42, 129, 1084, 1902]|145|563,1015|[0, 0, 0, 0]|-|bf8c0e313b25d79b…|fe458f94515b6696…|
