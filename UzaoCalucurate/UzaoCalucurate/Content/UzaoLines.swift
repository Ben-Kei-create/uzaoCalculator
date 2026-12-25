//
//  UzaoLines.swift
//  UzaoCalucurate
//
//  ウザオのセリフ集。すべてのセリフに id があり、一度見たものは「セリフ図鑑」に載る。
//  数字の豆知識は事実確認済みのものだけを入れる（あいまいなものは「〜と言われます」等にしない＝入れない）。
//

import Foundation

nonisolated struct UzaoLine: Identifiable, Equatable, Sendable {
    let id: String
    let text: String
    let mood: UzaoMood
    let category: UzaoLineCategory
}

nonisolated enum UzaoLineCategory: String, CaseIterable, Sendable {
    case number = "数字の豆知識"
    case shape = "数のかたち"
    case generic = "ひとこと"
    case error = "エラー"
    case greeting = "あいさつ"
    case poke = "つつかれ"
    case estimatePrompt = "見積もり出題"
    case verdict = "見積もり判定"
    case combo = "コンボ"
    case session = "ドリル・チャレンジ"
    case levelUp = "レベルアップ"
    case rapid = "連打"
}

nonisolated enum UzaoLines {

    // MARK: - 特定の数字（結果の表示文字列で引く）

    /// key は計算結果の表示文字列（UzaoBrain.formatResult の出力）と一致させる
    static let numbers: [String: (String, UzaoMood)] = [
        "0": ("無（ゼロ）。インドで生まれた概念ですね。虚無です。", .bored),
        "1": ("1は素数ではありません。定義を確認してくださいね。", .smug),
        "2": ("2。偶数の素数はこれだけ。特別扱いされたい気持ち、わかります？", .smug),
        "3": ("3。三人寄れば文殊の知恵。あなたは今、一人ですけど。", .smug),
        "4": ("4。いちばん小さい合成数です。四角くまとまりましたね。", .neutral),
        "5": ("5。正五角形の対角線と辺の比は黄金比になります。知ってました？", .smug),
        "6": ("6。最初の完全数（1+2+3=6）。完璧なのは数字だけですね。", .smug),
        "7": ("7。ラッキーセブン。…で、何かいいことありました？", .bored),
        "8": ("8。2の3乗。末広がりで縁起がいい、らしいですよ。", .happy),
        "9": ("9。各位の和が9の倍数なら9で割り切れます。便利でしょ。", .smug),
        "10": ("10。指が10本だから十進法。指が12本なら世界は違ってたかも。", .neutral),
        "11": ("11。サッカーの1チームの人数。ベンチからの応援、お疲れ様です。", .smug),
        "12": ("12。1ダース。約数が6個もある、人付き合いのいい数です。", .happy),
        "13": ("13。素数です。不吉扱いされがちですが、本人に罪はありません。", .neutral),
        "17": ("17。17年ごとに大発生するセミがいます。素数の周期です。", .impressed),
        "24": ("24。1日の時間。全部計算に使う気ですか？", .bored),
        "28": ("28。2番目の完全数。1+2+4+7+14=28。美しいでしょう。", .impressed),
        "31": ("31。31日まである月は1年に7回あります。", .smug),
        "39": ("39。サンキュー。…どういたしまして。", .happy),
        "42": ("42。あるSF小説で「生命、宇宙、そして万物の答え」とされた数です。", .smug),
        "47": ("47。日本の都道府県の数です。全部行きました？", .smug),
        "60": ("60。1分は60秒。古代バビロニアの六十進法の名残です。", .neutral),
        "64": ("64。2の6乗。チェス盤のマス目の数です。", .neutral),
        "88": ("88。星座の数も、ピアノの鍵盤の数も88です。", .impressed),
        "100": ("100。キリ番おめでとうございます。何ももらえませんけど。", .smug),
        "101": ("101。素数です。わりと見落とされがち。", .neutral),
        "108": ("108。除夜の鐘の回数。煩悩、減りました？", .smug),
        "110": ("110。本当に困ったら、電卓じゃなくて電話ですよ。", .shocked),
        "118": ("118。いま知られている元素の数です。", .impressed),
        "119": ("119。火事と救急は、電卓じゃ呼べませんよ。", .shocked),
        "120": ("120。5の階乗（1×2×3×4×5）。", .neutral),
        "128": ("128。2の7乗。", .neutral),
        "144": ("144。12の2乗。しかもフィボナッチ数。1以外でこの両方を満たすのは144だけです。", .impressed),
        "168": ("168。1週間の時間数（24×7）。今週、何時間計算しました？", .smug),
        "180": ("180。三角形の内角の和。どんな形の三角形でも、です。", .neutral),
        "206": ("206。大人の骨の数。だいたい206本です。", .neutral),
        "220": ("220。284と友愛数。お互いの約数の和が相手になる仲良しです。", .happy),
        "255": ("255。8bitで表せる最大値（2進数で11111111）。", .neutral),
        "256": ("256。2の8乗。8bitで表せる値の個数です（最大は255）。", .neutral),
        "284": ("284。220と友愛数。あなたにもそんな相手、います？", .smug),
        "314": ("314。3月14日は円周率の日。", .happy),
        "333": ("333。東京タワーの高さ（メートル）。", .neutral),
        "340": ("340。音の速さ、秒速およそ340メートル（気温15℃くらいのとき）。", .neutral),
        "360": ("360。円の一周の角度。約数が24個もあって割りやすいんです。", .smug),
        "365": ("365。1年の日数。うるう年は366日ですよ。", .neutral),
        "366": ("366。うるう年の日数。4年に1度…だいたいは。", .smug),
        "496": ("496。3番目の完全数。", .impressed),
        "512": ("512。2の9乗。", .neutral),
        "561": ("561。いちばん小さいカーマイケル数。素数のふりが上手い合成数です。", .smug),
        "634": ("634。東京スカイツリーの高さ（メートル）。「むさし」で覚えます。", .neutral),
        "666": ("666。1から36まで全部足すと666になります。", .shocked),
        "720": ("720。6の階乗。", .neutral),
        "777": ("777。確率論的にはただの数字ですが、おめでとうございます。", .happy),
        "1000": ("1000。千里の道も一歩から。今のが一歩目です。", .smug),
        "1024": ("1024。2の10乗。1KiB（キビバイト）の正体です。", .neutral),
        "1089": ("1089。3桁の数を逆に並べて引き、その答えを逆にして足す。あの手品の答えです。", .impressed),
        "1122": ("1122。いい夫婦。語呂合わせ、好きですね。", .happy),
        "1185": ("1185。鎌倉幕府の成立年として、今有力な説の一つです。", .smug),
        "1192": ("1192。いい国作ろう？ 今は1185年説が有力ですよ。", .smug),
        "1234": ("1234。順番に押しただけでは？", .bored),
        "1440": ("1440。1日の分数（24×60）。", .neutral),
        "1600": ("1600。関ヶ原の戦いの年。天下分け目ですね。", .impressed),
        "1603": ("1603。江戸幕府が開かれた年。", .neutral),
        "1729": ("1729。2通りの立方数の和で表せる最小の数。タクシー数とも呼ばれます。", .impressed),
        "1868": ("1868。明治元年です。", .neutral),
        "2025": ("2025。45の2乗。しかも1から9までの3乗の和です。", .impressed),
        "2048": ("2048。2の11乗。", .neutral),
        "2525": ("2525。ニコニコ。電卓は笑いませんけど。", .bored),
        "3600": ("3600。1時間の秒数。", .neutral),
        "3776": ("3776。富士山の高さ（メートル）。日本一の数です。", .impressed),
        "4096": ("4096。2の12乗。", .neutral),
        "4649": ("4649。よろしく。…で、何をよろしくされたんでしょう。", .smug),
        "5040": ("5040。7の階乗。プラトンが理想の国の市民の数に選んだ数です。", .impressed),
        "5963": ("5963。ごくろうさん。…いえ、あなたが、です。", .smug),
        "6174": ("6174。カプレカー定数。4桁の数で「大きい順−小さい順」を繰り返すと、ここに着きます。", .impressed),
        "8128": ("8128。4番目の完全数。古代から知られています。", .impressed),
        "8848": ("8848。エベレストの高さ、約8848メートル。", .impressed),
        "10000": ("10000。一万。万歩計の目標ですね。歩きました？", .smug),
        "12345": ("12345。押しただけですよね。わかってますよ。", .bored),
        "40320": ("40320。8の階乗。", .neutral),
        "65535": ("65535。16bitで表せる最大値。", .neutral),
        "65536": ("65536。2の16乗。", .neutral),
        "86400": ("86400。1日の秒数。今日の残り、計算してます？", .smug),
        "123456789": ("123456789。キーボードの練習でしょうか。", .bored),
        "299792458": ("299792458。光の速さ（m/秒）。定義なので誤差ゼロです。", .impressed),
        "1.414": ("1.414。√2ですね。ひとよひとよにひとみごろ。", .smug),
        "1.618": ("1.618。黄金比、だいたいこのくらい。", .impressed),
        "1.732": ("1.732。√3ですね。ひとなみにおごれや。", .smug),
        "2.236": ("2.236。√5ですね。ふじさんろくおうむなく。", .smug),
        "2.71828": ("ネイピア数e。自然対数の底ですね。", .impressed),
        "3.14": ("円周率。パイでも食べて落ち着いたらどうです？", .smug),
        "3.14159": ("円周率。もう少し桁、言えます？", .smug),
        "6.02": ("6.02。アボガドロ定数は6.02×10の23乗。モルの世界へようこそ。", .neutral),
        "9.8": ("重力加速度。地球に縛られている証拠ですね。", .bored),
        "9.81": ("9.81。重力加速度、ちょっと細かく言うとこう。", .smug),
        "0.5": ("0.5。半分。やる気も半分ですか？", .bored),
    ]

    // MARK: - 数のかたち（結果の性質で選ぶ）

    static let negative: [(String, UzaoMood)] = [
        ("マイナス。借金でないことを祈ります。", .shocked),
        ("ゼロより下へようこそ。寒くないですか？", .smug),
        ("負の数。気分まで沈まないでくださいね。", .neutral),
        ("マイナスでも、私の態度は変わりません。", .smug),
        ("引きすぎましたね。人生と同じです。", .bored),
    ]

    static let tiny: [(String, UzaoMood)] = [
        ("小さすぎて、目を細めないと見えません。", .smug),
        ("ほぼゼロ。でもゼロではない。その差が大事なんです。", .neutral),
        ("ミクロの世界ですね。顕微鏡、持ってます？", .smug),
        ("こんな小さい数、何に使うんです？", .bored),
    ]

    static let huge: [(String, UzaoMood)] = [
        ("大きい。…桁、数えました？", .shocked),
        ("国家予算か何かですか？", .shocked),
        ("天文学的。宇宙の話でもしてます？", .impressed),
        ("この桁数、読み上げられます？ 私は無理です。", .shocked),
        ("大きければいいってものじゃないですよ。", .smug),
    ]

    static let decimal: [(String, UzaoMood)] = [
        ("割り切れませんでしたね。世の中そんなものです。", .bored),
        ("小数点以下、気になります？ 私は気になりません。", .smug),
        ("端数が出ました。四捨五入は自己責任で。", .smug),
        ("きれいに終わらない数。嫌いじゃないです。", .neutral),
        ("小数。割り勘のときに揉めるやつですね。", .smug),
    ]

    static let palindrome: [(String, UzaoMood)] = [
        ("回文数。前から読んでも後ろから読んでも同じです。", .impressed),
        ("左右対称。なかなかの美しさ。", .impressed),
        ("たけやぶやけた、みたいな数ですね。", .happy),
    ]

    static let repdigit: [(String, UzaoMood)] = [
        ("ゾロ目。狙いました？", .shocked),
        ("全部同じ数字。そろいましたね。", .happy),
        ("ゾロ目。宝くじだったらよかったのに。", .smug),
    ]

    static let round: [(String, UzaoMood)] = [
        ("キリのいい数。気持ちいいですね。", .happy),
        ("ゼロがきれいに並びました。", .happy),
        ("切りがいい。そろそろ休憩します？", .sleepy),
    ]

    // MARK: - ふつうのひとこと

    static let generic: [(String, UzaoMood)] = [
        ("計算お疲れ様です。", .neutral),
        ("ふーん、そういう数字ですか。", .bored),
        ("で？ って感じの数字ですね。", .bored),
        ("はい、出ました。感想はありません。", .bored),
        ("まあまあの数字です。", .neutral),
        ("この数字、明日には忘れてますよ。", .smug),
        ("暗算でもいけたのでは？", .smug),
        ("電卓に頼りすぎていませんか？", .smug),
        ("計算は合ってます。私は間違えませんから。", .smug),
        ("その数字、何に使うんです？", .neutral),
        ("ほう。", .neutral),
        ("なるほど。…いえ、特に何も。", .bored),
        ("今日も数字と向き合ってますね。", .neutral),
        ("ちょっと休憩しません？", .sleepy),
        ("はい。次。", .bored),
        ("見積もりモード、使ってます？ 頭、なまりますよ。", .smug),
        ("この調子です。何の調子かは知りませんけど。", .neutral),
        ("数字は嘘をつきません。入力した人はともかく。", .smug),
        ("計算、楽しいですか？ 私は仕事なので。", .bored),
        ("いい数字…かどうかは、あなた次第です。", .neutral),
        ("ふむふむ。", .neutral),
        ("また会いましたね、数字さん。", .happy),
        ("さすがに、その計算は簡単でした。", .smug),
        ("押し間違い、してませんよね？", .smug),
        ("私に感謝してもいいんですよ。", .smug),
        ("その数字、ちょっと好きです。", .happy),
        ("…眠くなってきました。", .sleepy),
        ("はいはい、計算しましたよ。", .bored),
        ("この答え、自分で出せました？", .smug),
        ("わりと普通の答えですね。", .neutral),
    ]

    // MARK: - エラー

    static let divideByZero: [(String, UzaoMood)] = [
        ("0で割る？ 無限の彼方へどうぞ。", .annoyed),
        ("0では割れません。宇宙の決まりです。", .annoyed),
        ("0で割ろうとしましたね？ 見てましたよ。", .shocked),
        ("ゼロ除算。数学の先生に怒られますよ。", .annoyed),
        ("それをやると世界が壊れます。やめてください。", .shocked),
        ("割る数が0。いじわるですか？", .annoyed),
        ("0人で分けるケーキ、誰が食べるんです？", .smug),
        ("はい、エラー。予想どおりの行動ですね。", .smug),
    ]

    static let overflow: [(String, UzaoMood)] = [
        ("大きすぎます。宇宙でも数えてます？", .shocked),
        ("桁があふれました。私のキャパも超えています。", .shocked),
        ("計算できる範囲を超えました。欲張りすぎです。", .annoyed),
        ("無限大。もう数字じゃありません。", .shocked),
    ]

    // MARK: - あいさつ（起動時・クリア時）

    static let greetings: [(String, UzaoMood)] = [
        ("計算を始めましょう...", .neutral),
        ("また来たんですか。どうぞ。", .bored),
        ("はい、まっさらです。何を計算します？", .neutral),
        ("リセットしました。気持ちも新たに、どうぞ。", .happy),
        ("さて、今日はどんな数字を見せてくれます？", .smug),
        ("消しました。なかったことにはなりませんけど。", .smug),
        ("ゼロからやり直し。人生もこうだといいですね。", .smug),
        ("待ってましたよ。…別に待ってませんけど。", .smug),
    ]

    // MARK: - つつかれた時（3Dのウザオをタップ）

    /// 回数が増えるほど後ろのセリフに進む
    static let pokes: [(String, UzaoMood)] = [
        ("何です？", .neutral),
        ("呼びました？", .neutral),
        ("つつかないでください。", .annoyed),
        ("私は電卓の付属品ではありません。", .smug),
        ("用がないなら計算してください。", .bored),
        ("くすぐったいです。", .happy),
        ("またですか。", .annoyed),
        ("そこ、押すところじゃありません。", .annoyed),
        ("暇なんですか？", .smug),
        ("いい加減にしてください。", .annoyed),
        ("…数えてますからね。", .smug),
        ("目が回ります。", .shocked),
        ("そんなに私が好きですか。", .smug),
        ("もう反応しませんよ。", .bored),
        ("…。", .bored),
        ("……。", .sleepy),
        ("わかりました、負けです。何か計算しましょう。", .happy),
        ("つつき回数、記録しておきます。", .smug),
        ("あなたの指、疲れません？", .smug),
        ("これ、何かのトレーニングですか？", .shocked),
    ]

    // MARK: - 見積もりの出題

    static let estimatePrompts: [String] = [
        "{q}、だいたい幾つ？ 入力して＝",
        "{q}。答えを見る前に、予想をどうぞ。",
        "{q}。電卓に頼る前に、頭を使いましょう。",
        "{q}、ざっくりでいいので予想を。",
        "{q}。勘でもいいですよ。勘でも。",
        "{q}。さあ、何桁になりそう？",
        "{q}。見積もってから答え合わせです。",
        "{q}。ズルはなしですよ。",
    ]

    // MARK: - コンボ（見積もり連続合格）

    static let combos: [(Int, String, UzaoMood)] = [
        (3, "3連続合格。…まぐれでしょう？", .smug),
        (5, "5連続。ちょっと見直しました。", .impressed),
        (7, "7連続。ラッキーセブン、実力ですか？", .impressed),
        (10, "10連続！ 電卓、いらないのでは？", .shocked),
        (15, "15連続。私の仕事を奪わないでください。", .shocked),
        (20, "20連続。もう尊敬してもいいですか。", .impressed),
        (30, "30連続。人間電卓の誕生です。", .shocked),
        (50, "50連続…。私、引退します。", .sleepy),
    ]

    static let comboBreak: [(String, UzaoMood)] = [
        ("連続記録、ここで終わりです。残念でした。", .smug),
        ("コンボ切れ。油断しましたね。", .smug),
        ("はい、記録リセット。また一からどうぞ。", .happy),
    ]

    // MARK: - 連打

    static let rapid: [(Int, String, UzaoMood)] = [
        (10, "10回目の計算。手が温まってきましたね。", .neutral),
        (30, "30回目。今日はよく働きますね。", .impressed),
        (50, "50回目。そろそろ休憩しては？", .sleepy),
        (100, "100回連続計算。連打の達人です。", .shocked),
        (200, "200回。…何をそんなに計算してるんです？", .shocked),
    ]

    // MARK: - ドリル・チャレンジ

    static let sessionStart: [String] = [
        "{mode}。10問いきます。答えは見積もりで。",
        "{mode}スタート。電卓に甘えないでくださいね。",
        "{mode}。誤差20%以内なら合格です。",
    ]

    static let dailyStart: [String] = [
        "今日の5問。1日1回の真剣勝負です。",
        "今日の5問。連続記録、守れますか？",
        "今日の5問。さあ、頭を起こしてください。",
    ]

    static let timeAttackStart: [String] = [
        "60秒チャレンジ。時間内に何問合格できるか。",
        "60秒。迷っている暇はありませんよ。",
        "60秒チャレンジ、開始。手と頭を同時に。",
    ]

    /// 正解率ごとの総評（0〜20%, 〜50%, 〜80%, 〜99%, 100%）
    static let sessionResults: [[(String, UzaoMood)]] = [
        [("…今日は調子が悪かっただけ、ですよね？", .bored),
         ("電卓がないと生きていけないタイプですね。", .smug),
         ("伸びしろしかありません。前向きに。", .happy)],
        [("まあ、こんなものでしょう。", .bored),
         ("半分は合ってました。半分は。", .smug),
         ("もう一回やれば、もう少しいけますよ。", .neutral)],
        [("なかなかやりますね。", .impressed),
         ("悪くない。悪くないです。", .smug),
         ("その調子なら、もう一段上もいけるかも。", .happy)],
        [("おしい！ あと少しで満点でした。", .shocked),
         ("ほぼ完璧。ほぼ、ですけど。", .smug),
         ("ここまで来たら満点、見たいですね。", .impressed)],
        [("満点。…認めます。お見事です。", .impressed),
         ("全問合格。電卓、返品します？", .shocked),
         ("パーフェクト。今日はもう私の出番はありません。", .sleepy)],
    ]

    static let newBest: [(String, UzaoMood)] = [
        ("自己ベスト更新です。…ちょっと悔しい。", .impressed),
        ("記録更新。調子に乗らないでくださいね。", .smug),
        ("ベスト更新！ 今日は祝日にしましょう。", .happy),
    ]

    // MARK: - レベルアップ

    static let levelUps: [(String, UzaoMood)] = [
        ("レベルアップ。…別に、褒めてませんよ。", .smug),
        ("レベルが上がりました。私の評価も少しだけ。", .impressed),
        ("レベルアップ！ 新しい称号、似合ってます…たぶん。", .happy),
        ("また強くなりましたね。どこを目指してるんです？", .shocked),
        ("レベルアップ。電卓との付き合いも長くなりました。", .happy),
        ("上がりましたね。止まる気はないんですか？", .smug),
        ("おめでとうございます。棒読みですけど。", .bored),
        ("レベルアップ。次の称号まで、がんばってください。", .neutral),
    ]

    // MARK: - 図鑑用：全セリフの一覧（id 付き）

    /// 図鑑に載るセリフの一覧。id は「カテゴリ.番号」で固定（並びを変えると記録がずれるので末尾に追加すること）
    static let all: [UzaoLine] = {
        var lines: [UzaoLine] = []
        for key in numbers.keys.sorted(by: numberKeyOrder) {
            if let entry = numbers[key] {
                lines.append(UzaoLine(id: "num.\(key)", text: entry.0, mood: entry.1, category: .number))
            }
        }
        func add(_ prefix: String, _ items: [(String, UzaoMood)], _ category: UzaoLineCategory) {
            for (index, item) in items.enumerated() {
                lines.append(UzaoLine(id: "\(prefix).\(index)", text: item.0, mood: item.1, category: category))
            }
        }
        add("neg", negative, .shape)
        add("tiny", tiny, .shape)
        add("huge", huge, .shape)
        add("dec", decimal, .shape)
        add("pal", palindrome, .shape)
        add("rep", repdigit, .shape)
        add("round", round, .shape)
        add("gen", generic, .generic)
        add("div0", divideByZero, .error)
        add("ovf", overflow, .error)
        add("greet", greetings, .greeting)
        add("poke", pokes, .poke)
        for (index, text) in estimatePrompts.enumerated() {
            lines.append(UzaoLine(id: "ask.\(index)", text: text.replacingOccurrences(of: "{q}", with: "○○×○○"), mood: .smug, category: .estimatePrompt))
        }
        for verdict in EstimateVerdict.allCases {
            for (index, text) in verdict.comments.enumerated() {
                lines.append(UzaoLine(id: "verdict.\(verdict.key).\(index)", text: text, mood: verdict.mood, category: .verdict))
            }
        }
        for (count, text, mood) in combos {
            lines.append(UzaoLine(id: "combo.\(count)", text: text, mood: mood, category: .combo))
        }
        add("break", comboBreak, .combo)
        for (count, text, mood) in rapid {
            lines.append(UzaoLine(id: "rapid.\(count)", text: text, mood: mood, category: .rapid))
        }
        for (tier, items) in sessionResults.enumerated() {
            add("result\(tier)", items, .session)
        }
        add("best", newBest, .session)
        add("lvup", levelUps, .levelUp)
        return lines
    }()

    static let totalCount = all.count

    /// 数字キーを数値の小さい順に並べる（図鑑で見やすくするため）
    private static func numberKeyOrder(_ lhs: String, _ rhs: String) -> Bool {
        (Double(lhs) ?? 0) < (Double(rhs) ?? 0)
    }

    static func line(id: String) -> UzaoLine? {
        all.first { $0.id == id }
    }
}
