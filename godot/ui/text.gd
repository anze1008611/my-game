extends RefCounted
## 界面上的字。剧情台词在 data/story.json。
static var lang := "zh"
const W := {
	"start": ["开始讲故事", "Begin the story"], "solo": ["一个人练习（Tab 换人）", "Practise alone (Tab to swap)"], "pick": ["从哪一段开始", "Start from"], "settings": ["设置", "Settings"], "quit": ["退出", "Quit"], "back": ["返回", "Back"],
	"resume": ["继续", "Resume"], "again": ["重来这一段", "Restart this part"], "title": ["回到开头", "Back to the title"], "paused": ["针线先放一放", "Paused"],
	"quality": ["画质", "Quality"], "q-1": ["自动（现在：%s）", "Auto (now: %s)"], "q0": ["低", "Low"], "q1": ["中", "Medium"], "q2": ["高", "High"], "full": ["显示", "Display"], "full0": ["窗口", "Window"], "full1": ["全屏", "Full screen"],
	"bright": ["亮度", "Brightness"], "sfx": ["声音大小", "Sound volume"], "music": ["音乐大小", "Music volume"], "lang": ["语言", "Language"], "lang0": ["中文", "中文"], "lang1": ["English", "English"], "scheme": ["键位", "Keys"], "pads": ["手柄", "Gamepad"], "pads0": ["一个手柄给细妹", "One pad: Sai Mui"], "pads1": ["一个手柄给阿秀", "One pad: Ah Xiu"], "shake": ["画面晃动", "Screen shake"], "off": ["关", "Off"], "on": ["开", "On"], "test": ["试试键", "Test the keys"],
	"beat0": ["一、踏碓", "1. The tilt-hammer"], "beat1": ["二、灶火", "2. The fire"], "beat2": ["三、洗熊脸", "3. The bear's face"], "beat3": ["四、抬门杠", "4. The door bar"],
	"tip_menu": ["上下选，左右改，%s 或回车确定，Esc 返回", "Up/Down to choose, Left/Right to change, %s or Enter to confirm, Esc to go back"], "tip_test": ["两个人一起按住各自的键，看看有没有哪个不亮。有就换一套键位。按 Esc 返回", "Hold your keys together. If one stays dark, change the key set. Esc to go back"],
	"hint_key": ["H 看提示", "H for a hint"], "lost_pad": ["手柄断开了。键盘还能用", "Gamepad disconnected. The keyboard still works"], "new_pad": ["手柄接好了", "Gamepad connected"], "lower": ["画面有点卡，已经调低一档画质", "Quality lowered to keep it smooth"], "solo_tip": ["一个人练习：Tab 换人。换走的那个会保持蹲着、按住的动作", "Practice: Tab swaps sisters. The other one keeps crouching or holding"],
	"move": ["走", "Move"], "jump": ["跳", "Jump"], "crouch": ["蹲", "Crouch"], "failed": ["线缠住了，拆了重缝……", "Tangled. Unpick it and sew again..."], "skip": ["按任意键跳过", "Press any key to skip"],
	"time": ["缝了 %d 分 %02d 秒", "Sewn in %d min %02d s"], "stat": ["被兜住 %d 次　互相解开 %d 次　重来 %d 次", "Caught %d times · Untied %d times · Restarted %d times"], "replay": ["再讲一遍", "Tell it again"], "washed": ["洗掉 %d / 3", "Washed %d / 3"],
	"data_bad": ["data 文件夹里有个地方要改一下：", "Something in the data folder needs fixing:"], "any": ["按任意键继续", "Press any key"],
}
static func t(k: String) -> String: return W[k][0 if lang == "zh" else 1]
static func pick(d: Dictionary) -> String: return d[lang]
