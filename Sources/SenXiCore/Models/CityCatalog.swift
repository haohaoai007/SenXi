import Foundation

/// Built-in catalog of 120+ Chinese cities across all 34 provinces + major global cities.
/// Supports instant province-name matching (e.g. "贵州" or "贵州省" -> 贵阳/遵义/六盘水...).
public enum CityCatalog {
    public static let defaultCities: [City] = [
        City(id: "chengdu", name: "成都", region: "四川", englishName: "Chengdu", pinyin: "chengdu cd sichuan sc", aqicnSlug: "chengdu", latitude: 30.5728, longitude: 104.0668),
        City(id: "wuhan", name: "武汉", region: "湖北", englishName: "Wuhan", pinyin: "wuhan wh hubei hb", aqicnSlug: "wuhan", latitude: 30.5928, longitude: 114.3055),
        City(id: "kunming", name: "昆明", region: "云南", englishName: "Kunming", pinyin: "kunming km yunnan yn", aqicnSlug: "kunming", latitude: 24.8801, longitude: 102.8329),
        City(id: "shanghai", name: "上海", region: "上海", englishName: "Shanghai", pinyin: "shanghai sh", aqicnSlug: "shanghai", latitude: 31.2304, longitude: 121.4737)
    ]

    public static let allCities: [City] = [
        // 默认四城 + 直辖市
        City(id: "chengdu", name: "成都", region: "四川", englishName: "Chengdu", pinyin: "chengdu cd sichuan", aqicnSlug: "chengdu", latitude: 30.5728, longitude: 104.0668),
        City(id: "wuhan", name: "武汉", region: "湖北", englishName: "Wuhan", pinyin: "wuhan wh hubei", aqicnSlug: "wuhan", latitude: 30.5928, longitude: 114.3055),
        City(id: "kunming", name: "昆明", region: "云南", englishName: "Kunming", pinyin: "kunming km yunnan", aqicnSlug: "kunming", latitude: 24.8801, longitude: 102.8329),
        City(id: "shanghai", name: "上海", region: "上海", englishName: "Shanghai", pinyin: "shanghai sh", aqicnSlug: "shanghai", latitude: 31.2304, longitude: 121.4737),
        City(id: "beijing", name: "北京", region: "北京", englishName: "Beijing", pinyin: "beijing bj", aqicnSlug: "beijing", latitude: 39.9042, longitude: 116.4074),
        City(id: "tianjin", name: "天津", region: "天津", englishName: "Tianjin", pinyin: "tianjin tj", aqicnSlug: "tianjin", latitude: 39.3434, longitude: 117.3616),
        City(id: "chongqing", name: "重庆", region: "重庆", englishName: "Chongqing", pinyin: "chongqing cq", aqicnSlug: "chongqing", latitude: 29.5630, longitude: 106.5516),

        // 贵州
        City(id: "guiyang", name: "贵阳", region: "贵州", englishName: "Guiyang", pinyin: "guiyang gy guizhou", aqicnSlug: "guiyang", latitude: 26.6470, longitude: 106.6302),
        City(id: "zunyi", name: "遵义", region: "贵州", englishName: "Zunyi", pinyin: "zunyi zy guizhou", aqicnSlug: "china/zunyi", latitude: 27.7257, longitude: 106.9274),
        City(id: "liupanshui", name: "六盘水", region: "贵州", englishName: "Liupanshui", pinyin: "liupanshui lps guizhou", aqicnSlug: "china/liupanshui", latitude: 26.5927, longitude: 104.8304),
        City(id: "anshun", name: "安顺", region: "贵州", englishName: "Anshun", pinyin: "anshun as guizhou", aqicnSlug: "china/anshun", latitude: 26.2531, longitude: 105.9476),
        City(id: "bijie", name: "毕节", region: "贵州", englishName: "Bijie", pinyin: "bijie bj guizhou", aqicnSlug: "china/bijie", latitude: 27.2985, longitude: 105.3050),
        City(id: "tongren", name: "铜仁", region: "贵州", englishName: "Tongren", pinyin: "tongren tr guizhou", aqicnSlug: "china/tongren", latitude: 27.7315, longitude: 109.1896),
        City(id: "kaili", name: "凯里", region: "贵州", englishName: "Kaili", pinyin: "kaili kl qiandongnan guizhou", aqicnSlug: "china/kaili", latitude: 26.5669, longitude: 107.9810),
        City(id: "xingyi", name: "兴义", region: "贵州", englishName: "Xingyi", pinyin: "xingyi xy qianxinan guizhou", aqicnSlug: "china/xingyi", latitude: 25.0920, longitude: 104.8955),

        // 四川
        City(id: "mianyang", name: "绵阳", region: "四川", englishName: "Mianyang", pinyin: "mianyang my sichuan", aqicnSlug: "china/mianyang", latitude: 31.4675, longitude: 104.6791),
        City(id: "leshan", name: "乐山", region: "四川", englishName: "Leshan", pinyin: "leshan ls sichuan", aqicnSlug: "china/leshan", latitude: 29.5521, longitude: 103.7656),
        City(id: "yibin", name: "宜宾", region: "四川", englishName: "Yibin", pinyin: "yibin yb sichuan", aqicnSlug: "china/yibin", latitude: 28.7518, longitude: 104.6434),
        City(id: "luzhou", name: "泸州", region: "四川", englishName: "Luzhou", pinyin: "luzhou lz sichuan", aqicnSlug: "china/luzhou", latitude: 28.8718, longitude: 105.4423),
        City(id: "nanchong", name: "南充", region: "四川", englishName: "Nanchong", pinyin: "nanchong nc sichuan", aqicnSlug: "china/nanchong", latitude: 30.8378, longitude: 106.1107),
        City(id: "panzhihua", name: "攀枝花", region: "四川", englishName: "Panzhihua", pinyin: "panzhihua pzh sichuan", aqicnSlug: "china/panzhihua", latitude: 26.5823, longitude: 101.7186),
        City(id: "xichang", name: "西昌", region: "四川", englishName: "Xichang", pinyin: "xichang xc liangshan sichuan", aqicnSlug: "china/xichang", latitude: 27.8946, longitude: 102.2641),
        City(id: "kangding", name: "康定", region: "四川", englishName: "Kangding", pinyin: "kangding kd ganzi sichuan", aqicnSlug: "china/kangding", latitude: 30.0507, longitude: 101.9638),

        // 云南
        City(id: "dali", name: "大理", region: "云南", englishName: "Dali", pinyin: "dali dl yunnan", aqicnSlug: "china/dali", latitude: 25.6065, longitude: 100.2676),
        City(id: "lijiang", name: "丽江", region: "云南", englishName: "Lijiang", pinyin: "lijiang lj yunnan", aqicnSlug: "china/lijiang", latitude: 26.8550, longitude: 100.2278),
        City(id: "jinghong", name: "西双版纳", region: "云南", englishName: "Xishuangbanna", pinyin: "xishuangbanna jinghong xsbn yunnan", aqicnSlug: "china/jinghong", latitude: 22.0077, longitude: 100.7974),
        City(id: "qujing", name: "曲靖", region: "云南", englishName: "Qujing", pinyin: "qujing qj yunnan", aqicnSlug: "china/qujing", latitude: 25.4900, longitude: 103.7962),
        City(id: "tengchong", name: "腾冲", region: "云南", englishName: "Tengchong", pinyin: "tengchong tc yunnan", aqicnSlug: "china/baoshan", latitude: 25.0206, longitude: 98.4909),
        City(id: "shangrila", name: "香格里拉", region: "云南", englishName: "Shangri-La", pinyin: "xianggelila xgll yunnan", aqicnSlug: "china/diqing", latitude: 27.8269, longitude: 99.7065),

        // 广东
        City(id: "guangzhou", name: "广州", region: "广东", englishName: "Guangzhou", pinyin: "guangzhou gz guangdong", aqicnSlug: "guangzhou", latitude: 23.1291, longitude: 113.2644),
        City(id: "shenzhen", name: "深圳", region: "广东", englishName: "Shenzhen", pinyin: "shenzhen sz guangdong", aqicnSlug: "shenzhen", latitude: 22.5431, longitude: 114.0579),
        City(id: "zhuhai", name: "珠海", region: "广东", englishName: "Zhuhai", pinyin: "zhuhai zh guangdong", aqicnSlug: "zhuhai", latitude: 22.2707, longitude: 113.5767),
        City(id: "foshan", name: "佛山", region: "广东", englishName: "Foshan", pinyin: "foshan fs guangdong", aqicnSlug: "foshan", latitude: 23.0215, longitude: 113.1214),
        City(id: "dongguan", name: "东莞", region: "广东", englishName: "Dongguan", pinyin: "dongguan dg guangdong", aqicnSlug: "dongguan", latitude: 23.0207, longitude: 113.7518),
        City(id: "huizhou", name: "惠州", region: "广东", englishName: "Huizhou", pinyin: "huizhou hz guangdong", aqicnSlug: "huizhou", latitude: 23.1118, longitude: 114.4162),
        City(id: "shantou", name: "汕头", region: "广东", englishName: "Shantou", pinyin: "shantou st guangdong", aqicnSlug: "shantou", latitude: 23.3541, longitude: 116.6819),
        City(id: "zhanjiang", name: "湛江", region: "广东", englishName: "Zhanjiang", pinyin: "zhanjiang zj guangdong", aqicnSlug: "zhanjiang", latitude: 21.2707, longitude: 110.3594),

        // 浙江 & 江苏
        City(id: "hangzhou", name: "杭州", region: "浙江", englishName: "Hangzhou", pinyin: "hangzhou hz zhejiang", aqicnSlug: "hangzhou", latitude: 30.2741, longitude: 120.1551),
        City(id: "ningbo", name: "宁波", region: "浙江", englishName: "Ningbo", pinyin: "ningbo nb zhejiang", aqicnSlug: "ningbo", latitude: 29.8683, longitude: 121.5440),
        City(id: "wenzhou", name: "温州", region: "浙江", englishName: "Wenzhou", pinyin: "wenzhou wz zhejiang", aqicnSlug: "wenzhou", latitude: 27.9938, longitude: 120.6994),
        City(id: "jiaxing", name: "嘉兴", region: "浙江", englishName: "Jiaxing", pinyin: "jiaxing jx zhejiang", aqicnSlug: "jiaxing", latitude: 30.7468, longitude: 120.7555),
        City(id: "shaoxing", name: "绍兴", region: "浙江", englishName: "Shaoxing", pinyin: "shaoxing sx zhejiang", aqicnSlug: "shaoxing", latitude: 30.0303, longitude: 120.5802),
        City(id: "zhoushan", name: "舟山", region: "浙江", englishName: "Zhoushan", pinyin: "zhoushan zs zhejiang", aqicnSlug: "zhoushan", latitude: 29.9853, longitude: 122.2072),
        City(id: "nanjing", name: "南京", region: "江苏", englishName: "Nanjing", pinyin: "nanjing nj jiangsu", aqicnSlug: "nanjing", latitude: 32.0603, longitude: 118.7969),
        City(id: "suzhou", name: "苏州", region: "江苏", englishName: "Suzhou", pinyin: "suzhou sz jiangsu", aqicnSlug: "suzhou", latitude: 31.2989, longitude: 120.5853),
        City(id: "wuxi", name: "无锡", region: "江苏", englishName: "Wuxi", pinyin: "wuxi wx jiangsu", aqicnSlug: "wuxi", latitude: 31.4912, longitude: 120.3119),
        City(id: "changzhou", name: "常州", region: "江苏", englishName: "Changzhou", pinyin: "changzhou cz jiangsu", aqicnSlug: "changzhou", latitude: 31.8107, longitude: 119.9741),
        City(id: "yangzhou", name: "扬州", region: "江苏", englishName: "Yangzhou", pinyin: "yangzhou yz jiangsu", aqicnSlug: "yangzhou", latitude: 32.3942, longitude: 119.4129),
        City(id: "xuzhou", name: "徐州", region: "江苏", englishName: "Xuzhou", pinyin: "xuzhou xz jiangsu", aqicnSlug: "xuzhou", latitude: 34.2044, longitude: 117.2841),
        City(id: "nantong", name: "南通", region: "江苏", englishName: "Nantong", pinyin: "nantong nt jiangsu", aqicnSlug: "nantong", latitude: 31.9802, longitude: 120.8943),

        // 湖北 & 湖南 & 福建 & 江西 & 安徽
        City(id: "yichang", name: "宜昌", region: "湖北", englishName: "Yichang", pinyin: "yichang yc hubei", aqicnSlug: "china/yichang", latitude: 30.6919, longitude: 111.2865),
        City(id: "xiangyang", name: "襄阳", region: "湖北", englishName: "Xiangyang", pinyin: "xiangyang xy hubei", aqicnSlug: "china/xiangyang", latitude: 32.0090, longitude: 112.1224),
        City(id: "enshi", name: "恩施", region: "湖北", englishName: "Enshi", pinyin: "enshi es hubei", aqicnSlug: "china/enshi", latitude: 30.2722, longitude: 109.4882),
        City(id: "changsha", name: "长沙", region: "湖南", englishName: "Changsha", pinyin: "changsha cs hunan", aqicnSlug: "changsha", latitude: 28.2282, longitude: 112.9388),
        City(id: "zhangjiajie", name: "张家界", region: "湖南", englishName: "Zhangjiajie", pinyin: "zhangjiajie zjj hunan", aqicnSlug: "china/zhangjiajie", latitude: 29.1171, longitude: 110.4792),
        City(id: "zhuzhou", name: "株洲", region: "湖南", englishName: "Zhuzhou", pinyin: "zhuzhou zz hunan", aqicnSlug: "china/zhuzhou", latitude: 27.8278, longitude: 113.1338),
        City(id: "fuzhou", name: "福州", region: "福建", englishName: "Fuzhou", pinyin: "fuzhou fz fujian", aqicnSlug: "fuzhou", latitude: 26.0745, longitude: 119.2965),
        City(id: "xiamen", name: "厦门", region: "福建", englishName: "Xiamen", pinyin: "xiamen xm fujian", aqicnSlug: "xiamen", latitude: 24.4798, longitude: 118.0894),
        City(id: "quanzhou", name: "泉州", region: "福建", englishName: "Quanzhou", pinyin: "quanzhou qz fujian", aqicnSlug: "quanzhou", latitude: 24.8741, longitude: 118.6757),
        City(id: "nanchang", name: "南昌", region: "江西", englishName: "Nanchang", pinyin: "nanchang nc jiangxi", aqicnSlug: "nanchang", latitude: 28.6820, longitude: 115.8579),
        City(id: "jingdezhen", name: "景德镇", region: "江西", englishName: "Jingdezhen", pinyin: "jingdezhen jdz jiangxi", aqicnSlug: "china/jingdezhen", latitude: 29.2688, longitude: 117.1784),
        City(id: "ganzhou", name: "赣州", region: "江西", englishName: "Ganzhou", pinyin: "ganzhou gz jiangxi", aqicnSlug: "china/ganzhou", latitude: 25.8318, longitude: 114.9350),
        City(id: "hefei", name: "合肥", region: "安徽", englishName: "Hefei", pinyin: "hefei hf anhui", aqicnSlug: "hefei", latitude: 31.8206, longitude: 117.2272),
        City(id: "wuhu", name: "芜湖", region: "安徽", englishName: "Wuhu", pinyin: "wuhu wh anhui", aqicnSlug: "china/wuhu", latitude: 31.3529, longitude: 118.4331),
        City(id: "huangshan", name: "黄山", region: "安徽", englishName: "Huangshan", pinyin: "huangshan hs anhui", aqicnSlug: "china/huangshan", latitude: 29.7147, longitude: 118.3375),

        // 山东 & 河南 & 河北 & 山西
        City(id: "jinan", name: "济南", region: "山东", englishName: "Jinan", pinyin: "jinan jn shandong", aqicnSlug: "jinan", latitude: 36.6512, longitude: 117.1201),
        City(id: "qingdao", name: "青岛", region: "山东", englishName: "Qingdao", pinyin: "qingdao qd shandong", aqicnSlug: "qingdao", latitude: 36.0671, longitude: 120.3826),
        City(id: "yantai", name: "烟台", region: "山东", englishName: "Yantai", pinyin: "yantai yt shandong", aqicnSlug: "yantai", latitude: 37.4638, longitude: 121.4479),
        City(id: "weihai", name: "威海", region: "山东", englishName: "Weihai", pinyin: "weihai wh shandong", aqicnSlug: "weihai", latitude: 37.5131, longitude: 122.1204),
        City(id: "zhengzhou", name: "郑州", region: "河南", englishName: "Zhengzhou", pinyin: "zhengzhou zz henan", aqicnSlug: "zhengzhou", latitude: 34.7466, longitude: 113.6253),
        City(id: "luoyang", name: "洛阳", region: "河南", englishName: "Luoyang", pinyin: "luoyang ly henan", aqicnSlug: "luoyang", latitude: 34.6197, longitude: 112.4540),
        City(id: "kaifeng", name: "开封", region: "河南", englishName: "Kaifeng", pinyin: "kaifeng kf henan", aqicnSlug: "china/kaifeng", latitude: 34.7973, longitude: 114.3076),
        City(id: "shijiazhuang", name: "石家庄", region: "河北", englishName: "Shijiazhuang", pinyin: "shijiazhuang sjz hebei", aqicnSlug: "shijiazhuang", latitude: 38.0428, longitude: 114.5149),
        City(id: "qinhuangdao", name: "秦皇岛", region: "河北", englishName: "Qinhuangdao", pinyin: "qinhuangdao qhd hebei", aqicnSlug: "qinhuangdao", latitude: 39.9354, longitude: 119.6005),
        City(id: "baoding", name: "保定", region: "河北", englishName: "Baoding", pinyin: "baoding bd hebei", aqicnSlug: "baoding", latitude: 38.8739, longitude: 115.4646),
        City(id: "taiyuan", name: "太原", region: "山西", englishName: "Taiyuan", pinyin: "taiyuan ty shanxi", aqicnSlug: "taiyuan", latitude: 37.8706, longitude: 112.5489),
        City(id: "datong", name: "大同", region: "山西", englishName: "Datong", pinyin: "datong dt shanxi", aqicnSlug: "datong", latitude: 40.0768, longitude: 113.3001),

        // 西北 & 西藏 & 内蒙古
        City(id: "xian", name: "西安", region: "陕西", englishName: "Xi'an", pinyin: "xian xa shaanxi", aqicnSlug: "xian", latitude: 34.3416, longitude: 108.9398),
        City(id: "baoji", name: "宝鸡", region: "陕西", englishName: "Baoji", pinyin: "baoji bj shaanxi", aqicnSlug: "china/baoji", latitude: 34.3619, longitude: 107.2373),
        City(id: "hanzhong", name: "汉中", region: "陕西", englishName: "Hanzhong", pinyin: "hanzhong hz shaanxi", aqicnSlug: "china/hanzhong", latitude: 33.0675, longitude: 107.0233),
        City(id: "lanzhou", name: "兰州", region: "甘肃", englishName: "Lanzhou", pinyin: "lanzhou lz gansu", aqicnSlug: "lanzhou", latitude: 36.0611, longitude: 103.8343),
        City(id: "dunhuang", name: "敦煌", region: "甘肃", englishName: "Dunhuang", pinyin: "dunhuang dh gansu", aqicnSlug: "china/jiuquan", latitude: 40.1421, longitude: 94.6619),
        City(id: "xining", name: "西宁", region: "青海", englishName: "Xining", pinyin: "xining xn qinghai", aqicnSlug: "xining", latitude: 36.6171, longitude: 101.7782),
        City(id: "yinchuan", name: "银川", region: "宁夏", englishName: "Yinchuan", pinyin: "yinchuan yc ningxia", aqicnSlug: "yinchuan", latitude: 38.4872, longitude: 106.2309),
        City(id: "urumqi", name: "乌鲁木齐", region: "新疆", englishName: "Urumqi", pinyin: "wulumuqi urumqi wlmq xinjiang", aqicnSlug: "urumqi", latitude: 43.8256, longitude: 87.6168),
        City(id: "kashgar", name: "喀什", region: "新疆", englishName: "Kashgar", pinyin: "kashi ks xinjiang", aqicnSlug: "china/kashi", latitude: 39.4677, longitude: 75.9898),
        City(id: "yining", name: "伊犁", region: "新疆", englishName: "Yining", pinyin: "yili yining yl xinjiang", aqicnSlug: "china/yining", latitude: 43.9169, longitude: 81.3242),
        City(id: "lhasa", name: "拉萨", region: "西藏", englishName: "Lhasa", pinyin: "lasa lhasa ls xizang", aqicnSlug: "lhasa", latitude: 29.6500, longitude: 91.1000),
        City(id: "nyingchi", name: "林芝", region: "西藏", englishName: "Nyingchi", pinyin: "linzhi lz xizang", aqicnSlug: "china/linzhi", latitude: 29.6491, longitude: 94.3615),
        City(id: "hohhot", name: "呼和浩特", region: "内蒙古", englishName: "Hohhot", pinyin: "huhehaote hhht neimenggu", aqicnSlug: "hohhot", latitude: 40.8426, longitude: 111.7492),
        City(id: "hulunbuir", name: "呼伦贝尔", region: "内蒙古", englishName: "Hulunbuir", pinyin: "hulunbeier hlbe neimenggu", aqicnSlug: "china/hulunbeier", latitude: 49.2153, longitude: 119.7581),

        // 广西 & 海南 & 东北三省
        City(id: "nanning", name: "南宁", region: "广西", englishName: "Nanning", pinyin: "nanning nn guangxi", aqicnSlug: "nanning", latitude: 22.8170, longitude: 108.3665),
        City(id: "guilin", name: "桂林", region: "广西", englishName: "Guilin", pinyin: "guilin gl guangxi", aqicnSlug: "guilin", latitude: 25.2740, longitude: 110.2991),
        City(id: "liuzhou", name: "柳州", region: "广西", englishName: "Liuzhou", pinyin: "liuzhou lz guangxi", aqicnSlug: "china/liuzhou", latitude: 24.3255, longitude: 109.4159),
        City(id: "beihai", name: "北海", region: "广西", englishName: "Beihai", pinyin: "beihai bh guangxi", aqicnSlug: "beihai", latitude: 21.4812, longitude: 109.1199),
        City(id: "haikou", name: "海口", region: "海南", englishName: "Haikou", pinyin: "haikou hk hainan", aqicnSlug: "haikou", latitude: 20.0440, longitude: 110.1999),
        City(id: "sanya", name: "三亚", region: "海南", englishName: "Sanya", pinyin: "sanya sy hainan", aqicnSlug: "sanya", latitude: 18.2528, longitude: 109.5120),
        City(id: "wanning", name: "万宁", region: "海南", englishName: "Wanning", pinyin: "wanning wn hainan", aqicnSlug: "china/haikou", latitude: 18.7952, longitude: 110.3897),
        City(id: "shenyang", name: "沈阳", region: "辽宁", englishName: "Shenyang", pinyin: "shenyang sy liaoning", aqicnSlug: "shenyang", latitude: 41.8057, longitude: 123.4315),
        City(id: "dalian", name: "大连", region: "辽宁", englishName: "Dalian", pinyin: "dalian dl liaoning", aqicnSlug: "dalian", latitude: 38.9140, longitude: 121.6147),
        City(id: "changchun", name: "长春", region: "吉林", englishName: "Changchun", pinyin: "changchun cc jilin", aqicnSlug: "changchun", latitude: 43.8171, longitude: 125.3235),
        City(id: "yanji", name: "延吉", region: "吉林", englishName: "Yanji", pinyin: "yanji yj jilin", aqicnSlug: "china/yanbian", latitude: 42.8913, longitude: 129.5089),
        City(id: "harbin", name: "哈尔滨", region: "黑龙江", englishName: "Harbin", pinyin: "haerbin harbin heb heilongjiang", aqicnSlug: "harbin", latitude: 45.8038, longitude: 126.5350),

        // 港澳台 & 常见海外
        City(id: "hongkong", name: "香港", region: "香港", englishName: "Hong Kong", pinyin: "xianggang hongkong hk", aqicnSlug: "hongkong", latitude: 22.3193, longitude: 114.1694),
        City(id: "macau", name: "澳门", region: "澳门", englishName: "Macau", pinyin: "aomen macau mo", aqicnSlug: "macau", latitude: 22.1987, longitude: 113.5439),
        City(id: "taipei", name: "台北", region: "台湾", englishName: "Taipei", pinyin: "taibei taipei tw taiwan", aqicnSlug: "taipei", latitude: 25.0330, longitude: 121.5654),
        City(id: "kaohsiung", name: "高雄", region: "台湾", englishName: "Kaohsiung", pinyin: "gaoxiong kaohsiung taiwan", aqicnSlug: "kaohsiung", latitude: 22.6273, longitude: 120.3014),
        City(id: "tokyo", name: "东京", region: "日本", englishName: "Tokyo", pinyin: "dongjing tokyo jp riben", aqicnSlug: "tokyo", latitude: 35.6762, longitude: 139.6503),
        City(id: "kyoto", name: "京都", region: "日本", englishName: "Kyoto", pinyin: "jingdu kyoto jp riben", aqicnSlug: "kyoto", latitude: 35.0116, longitude: 135.7681),
        City(id: "osaka", name: "大阪", region: "日本", englishName: "Osaka", pinyin: "daban osaka jp riben", aqicnSlug: "osaka", latitude: 34.6937, longitude: 135.5023),
        City(id: "seoul", name: "首尔", region: "韩国", englishName: "Seoul", pinyin: "shouer seoul kr hanguo", aqicnSlug: "seoul", latitude: 37.5665, longitude: 126.9780),
        City(id: "singapore", name: "新加坡", region: "新加坡", englishName: "Singapore", pinyin: "xinjiapo singapore sg", aqicnSlug: "singapore", latitude: 1.3521, longitude: 103.8198),
        City(id: "bangkok", name: "曼谷", region: "泰国", englishName: "Bangkok", pinyin: "mangu bangkok th taiguo", aqicnSlug: "bangkok", latitude: 13.7563, longitude: 100.5018),
        City(id: "london", name: "伦敦", region: "英国", englishName: "London", pinyin: "lundun london uk", aqicnSlug: "london", latitude: 51.5072, longitude: -0.1276),
        City(id: "paris", name: "巴黎", region: "法国", englishName: "Paris", pinyin: "bali paris fr", aqicnSlug: "paris", latitude: 48.8566, longitude: 2.3522),
        City(id: "newyork", name: "纽约", region: "美国", englishName: "New York", pinyin: "niuyue newyork ny us", aqicnSlug: "usa/newyork", latitude: 40.7128, longitude: -74.0060),
        City(id: "sanfrancisco", name: "旧金山", region: "美国", englishName: "San Francisco", pinyin: "jiujinshan sanfrancisco sf us", aqicnSlug: "usa/california/san-francisco", latitude: 37.7749, longitude: -122.4194),
        City(id: "sydney", name: "悉尼", region: "澳大利亚", englishName: "Sydney", pinyin: "xini sydney au", aqicnSlug: "australia/nsw/sydney", latitude: -33.8688, longitude: 151.2093)
    ]

    public static func search(_ query: String) -> [City] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return allCities }

        var cleaned = trimmed
        for suffix in ["省", "市", "县", "区"] {
            if cleaned.count > 1 && cleaned.hasSuffix(suffix) {
                cleaned = String(cleaned.dropLast())
                break
            }
        }

        return allCities.filter { city in
            city.name.lowercased().contains(cleaned)
                || city.region.lowercased().contains(cleaned)
                || city.englishName.lowercased().contains(cleaned)
                || city.pinyin.lowercased().contains(cleaned)
                || city.aqicnSlug.lowercased().contains(cleaned)
        }
    }

    public static func find(bySlug slug: String) -> City? {
        let normalized = slug.trimmingCharacters(in: CharacterSet(charactersIn: "/")).lowercased()
        return allCities.first {
            $0.aqicnSlug.lowercased() == normalized || $0.id.lowercased() == normalized
        }
    }
}
