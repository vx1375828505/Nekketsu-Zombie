# batch12_2026-12-30 清单

敌人/Boss补齐组 + 场景单件/道具/UI组,共40张原图+40张透明版。生图空间 action 在子代理不可用,本批用 media 生图 4 张网格原图(source_sheets/)连通域切分,深灰底抠透明,原尺寸不降分辨率不量化,正常比例非Q版,敌人朝左,搞笑夸张。

## 本批产物
- enemy/ 8变种×walk/attack=16(bomber/spitter/armored/screamer/leaper/vampire/giant/butcher;hurt/death已有batch4 16张,合齐每种4姿势)
- boss/ street_boss+final_boss ×walk/attack/hurt/death=8
- scene/ 黄昏町分层单件4: dusk_sky_strip(不透明条)/far_rooftops_strip/mid_shopfront_facade/road_asphalt_strip(不透明条)
- prop/ 可破坏道具8: 木箱/红油桶/售货机/路锥/垃圾桶/木路障/沙袋/霓虹牌
- ui/ 4: Boss血条框/连击徽章框/小地图框/对话框框(无文字)
- transparent/ 同名透明版40(天空/路面为不透明矩形条,全alpha)
- contact_batch12.jpg 接触表已逐格目检;batch12_manifest.json 逐张尺寸/sha256/alpha校验,异常0
- 锚点:切分图为紧凑画布+14px边距,脚底近alpha_bbox底边,组装按alpha_bbox底边中心对齐

## 复用不重画
- Gemini #35(5ca7b08)9位NPC+3张场景基准+普通僵尸图集34帧择优复用,本批未复制未重画
- batch4敌人hurt/death 16张、场景6、特效8、UI8已有

## 剩余缺口(未假装补完)
- 8关×5层分层场景:本批仅黄昏町通用4件,缺前景件及其余7关全套
- 敌人/Boss每动作仅1关键姿势,walk/attack循环中间帧待加密(同主角batch10/11方式)
- NPC头像缺件(#35九位之外待Dot/Codex清单)、道具破损/摧毁状态、UI按钮状态
- 残余:leaper_walk臂间灰影、vending_machine右侧小噪点;切分图宽约360-767px低于主角单张1152x2048,如Dot要求需生图空间逐张重生高清版

未拼装、未改代码、未合main、未发版。
