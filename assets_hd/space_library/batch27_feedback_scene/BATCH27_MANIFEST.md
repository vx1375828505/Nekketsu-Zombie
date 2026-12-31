# batch27_feedback_scene 清单

场景元素反馈连续组6组×4帧共24张(道具被打飞/垃圾桶盖旋转/轮胎弹跳/招牌摇晃掉落/路面滑痕尘土/雨溅落叶风卷),深灰底原图+透明版,横图,无人物无文字。来源:热血生图空间3 id21-44。

## 产物
- scene/ 原图24(横图,原图直出不压缩)
- transparent/scene/ 透明版24(原尺寸RGBA,连通域抠深灰底+2px羽化)
- contact_batch27.jpg(6行组×4列帧)/ queue.json / batch27_manifest.json

## 锚点/播放
横图原图直出不压缩;每组4帧同物同机位同尺度,按01->04顺序播放;透明版保留原尺寸勿裁切,拼装按alpha_bbox/center/bottom_y归一化;建议8-12fps循环或一次性播放

## 目检
{'alpha_note': 'signboard/road/weather及tire_02/03 alpha覆盖60-84%,系整幅背景未抠除,非抠图失败;prop/trash_lid组抠图干净(22-43%)。', 'edge_contact': 'prop_flyaway_02四边/prop_flyaway_04顶/tire_bounce_01左右顶/tire_bounce_02左右底/signboard_drop_04四边', 'groups': {'prop_flyaway': '01木箱+红路锥+油桶齐,星星爆发,油桶拍扁,路锥未弯折仍直立;02底排三道具仍落地+多一小木箱,上方另飞一木箱且顶部霓虹管道背景条贴四边截断(corner alpha,四边贴边);03路锥拉长成尖刺夸张到位,油桶偏绿漂移,三物分离;04多出一面画框/镜面道具,三道具回落地面,路锥变小,顶部贴边。', 'road_skid_dust': '四帧全是整幅巷道街道场景而非孤立滑痕+尘土;02 S形滑痕+03螺旋尘云递进可见,01滑痕过小几乎看不见,04滑痕消失只剩湿街;背景逐帧漂移。作场景板可用,作特效精灵须重生。', 'signboard_drop': '青板橙圆徽无字一致,但01/02误出整幅夜城背景矩形;03砖墙背景+一帧内三块招牌(把序列画进单帧);04多块撕裂招牌+锁链铺满全帧四角alpha贴边。整组不能作透明精灵,建议重生孤立版或作场景板。', 'tire_bounce': '01拍扁到位但左右上角色街道霓虹碎片贴边截断;02误出整幅城市街道背景,轮胎竖拉长;03误出整幅深色科技背景矩形且只剩轮毂无胎面;04干净透明+尘土,轮胎正常。组内背景/尺度不连续,01-03建议重生孤立版。', 'trash_lid_spin': '四帧桶盖+香蕉皮一致(香蕉皮提前全程出现),01弹起星星,02多一UFO状圆盘在右上,03侧立旋转+纸团到位,04减速摇晃;尺度01/02偏大03/04偏小,拼装按bbox归一化。本批相对最可用。', 'weather_rain_leaf': '四帧全是整幅雨夜城市/巷道背景而非孤立雨叶;01斜雨落叶,02叶螺旋,03叶龙卷最强,04风卷右移散落,递进成立;alpha覆盖70-84%为背景矩形。作天气场景板可用,作特效精灵须重生。'}, 'method': 'contact_batch27.jpg 6行组x4列逐格目检(透明版棋盘底)', 'overall': '24张无人物、无可读文字;夸张度总体够(拍扁/拉长/旋转/星星/运动弧),但多组误出整幅街道建筑背景而非深灰底孤立元素,透明版保留背景矩形,不能直接当透明精灵用,须Dot/Codex定版:接受作场景板或重生孤立版。bad(角alpha>10)4张:prop_flyaway_02/tire_bounce_01/tire_bounce_02/signboard_drop_04;dup_hashes为空。', 'residuals': ['signboard_drop/road_skid_dust/weather_rain_leaf整组+ tire_bounce_01/02/03 + prop_flyaway_02顶部:误出街道建筑背景,透明版为背景矩形,待Dot定版(场景板接受或重生孤立深灰底版)', 'prop_flyaway_04多画框道具、trash_lid_spin_02多UFO圆盘、signboard_drop_03三板同帧/04多板:换物/增物漂移', 'bad 4张角alpha残余与5张贴边见上;无重复hash', '每组仅4帧,加密帧后续补;真机/实机未测,拼装归Codex']}

## 残余
每组仅4帧连续,加密帧后续批次补;滑痕/尘土/雨溅为半透明感特效,抠图后alpha边缘待Codex游戏内验收;只美术不拼装不合main不发版

## 文件明细
|文件|尺寸|原图字节|透明字节|alpha%|bbox|center|贴边|raw_sha256|
|---|---|---|---|---|---|---|---|---|
|prop_flyaway_01.webp|[2048, 1152]|340542|259300|31.57|[65, 157, 1984, 975]|[1024, 566]|{'left': False, 'right': False, 'top': False, 'bottom': False}|dd39f45e774c937a…|
|prop_flyaway_02.webp|[2048, 1152]|423384|347542|41.36|[0, 0, 2047, 1151]|[1023, 575]|{'left': True, 'right': True, 'top': True, 'bottom': True}|37470b370b6fef3d…|
|prop_flyaway_03.webp|[2048, 1152]|246240|190640|23.07|[27, 10, 2015, 1096]|[1021, 553]|{'left': False, 'right': False, 'top': False, 'bottom': False}|f9bae50a7b6c4593…|
|prop_flyaway_04.webp|[2048, 1152]|443906|347144|43.51|[131, 0, 1863, 1130]|[997, 565]|{'left': False, 'right': False, 'top': True, 'bottom': False}|cff12d6d60a7b9be…|
|trash_lid_spin_01.webp|[2048, 1152]|301968|233002|31.46|[307, 92, 1766, 1060]|[1036, 576]|{'left': False, 'right': False, 'top': False, 'bottom': False}|27ee9b082b696e09…|
|trash_lid_spin_02.webp|[2048, 1152]|332132|252874|34.03|[206, 27, 2016, 1071]|[1111, 549]|{'left': False, 'right': False, 'top': False, 'bottom': False}|c942c571bf392cdc…|
|trash_lid_spin_03.webp|[2048, 1152]|279228|216120|24.66|[410, 90, 1578, 1048]|[994, 569]|{'left': False, 'right': False, 'top': False, 'bottom': False}|6eff39d921965b3a…|
|trash_lid_spin_04.webp|[2048, 1152]|209552|139098|22.47|[482, 91, 1661, 998]|[1071, 544]|{'left': False, 'right': False, 'top': False, 'bottom': False}|0a3b1f1100c23c47…|
|tire_bounce_01.webp|[2048, 1152]|365676|302040|28.23|[0, 0, 2047, 973]|[1023, 486]|{'left': True, 'right': True, 'top': True, 'bottom': False}|dda0897aaacc8ef5…|
|tire_bounce_02.webp|[2048, 1152]|375844|299328|47.45|[0, 33, 2047, 1151]|[1023, 592]|{'left': True, 'right': True, 'top': False, 'bottom': True}|ba2eef98762a2acf…|
|tire_bounce_03.webp|[2048, 1152]|442952|285878|70.52|[147, 95, 1885, 1057]|[1016, 576]|{'left': False, 'right': False, 'top': False, 'bottom': False}|a198b129cd355316…|
|tire_bounce_04.webp|[2048, 1152]|232366|158462|22.31|[558, 128, 1634, 1051]|[1096, 589]|{'left': False, 'right': False, 'top': False, 'bottom': False}|6e596b67925daa91…|
|signboard_drop_01.webp|[2048, 1152]|405494|267296|66.21|[175, 112, 1872, 1041]|[1023, 576]|{'left': False, 'right': False, 'top': False, 'bottom': False}|1df2bffe84a0e128…|
|signboard_drop_02.webp|[2048, 1152]|439430|285754|77.73|[95, 80, 1952, 1072]|[1023, 576]|{'left': False, 'right': False, 'top': False, 'bottom': False}|ec4ac3a6a8de4d57…|
|signboard_drop_03.webp|[2048, 1152]|395110|254264|65.02|[133, 142, 1914, 1009]|[1023, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|1dab87a5479ac136…|
|signboard_drop_04.webp|[2048, 1152]|536084|415062|84.3|[0, 0, 2047, 1151]|[1023, 575]|{'left': True, 'right': True, 'top': True, 'bottom': True}|5eabb0a5454db195…|
|road_skid_dust_01.webp|[2048, 1152]|369480|268724|71.75|[104, 99, 1944, 1052]|[1024, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|62a2127cb4a54cc5…|
|road_skid_dust_02.webp|[2048, 1152]|588684|398032|61.07|[257, 95, 1790, 1057]|[1023, 576]|{'left': False, 'right': False, 'top': False, 'bottom': False}|ff8737da7996e197…|
|road_skid_dust_03.webp|[2048, 1152]|575456|383010|74.84|[100, 95, 1948, 1056]|[1024, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|c743966955be17af…|
|road_skid_dust_04.webp|[2048, 1152]|404658|265272|60.85|[226, 126, 1821, 1025]|[1023, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|c3f014f7958a4d11…|
|weather_rain_leaf_01.webp|[2048, 1152]|586394|411074|70.06|[119, 115, 1928, 1036]|[1023, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|da88161964f925f8…|
|weather_rain_leaf_02.webp|[2048, 1152]|652378|456306|72.2|[144, 95, 1904, 1069]|[1024, 582]|{'left': False, 'right': False, 'top': False, 'bottom': False}|0c2fd494620f8123…|
|weather_rain_leaf_03.webp|[2048, 1152]|753926|563772|84.45|[68, 51, 1980, 1100]|[1024, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|40cf4adbf34e8663…|
|weather_rain_leaf_04.webp|[2048, 1152]|607600|426468|75.53|[95, 94, 1952, 1057]|[1023, 575]|{'left': False, 'right': False, 'top': False, 'bottom': False}|1fa970731b1f9eda…|
