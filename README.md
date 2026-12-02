# 猫交班 · CatShift

信长是只琥珀眼、粉鼻头的白猫。西蒙斯有一圈蓬松的棕色长毛，歇下来喜欢把两只前爪交叠。它们俩在屏幕角落的小木桌前轮班。点黄铜铃就能换猫，也可以摸摸头，或给正值班的那只抛一块鱼饼干。

- **隐私**　CatShift 全部离线运行。「跟随全局打字」首次使用时默认关闭。即使主动开启，敲击也只会触发猫爪动画，应用不会保存你输入的内容。可以自行核对两个平台的实现。[Mac 源码](Sources/PetApp.swift) · [Mac 沙盒权限声明](Entitlements.plist) · [Windows 源码](windows/main.cpp)
- **平台支持**　Mac 版适用于 Apple 芯片、macOS 13 或更高版本。Windows 首个试用版面向 Windows 11 x64（Intel / AMD），以免安装压缩包分享。

![信长与西蒙斯在桌前碰爪、对峙、贴贴和接鱼饼干](Media/CatShift.gif)

## 在 Windows 11 上玩

把 `CatShift-Windows11-x64.zip` 发给朋友，解压后双击 `CatShift.exe`。动画和声音都在程序里，压缩包另附音效署名。运行只需普通用户权限。这个试用版尚未做 Windows 代码签名，系统可能提示发布者未知。

- **先敲铃试试**　信长第一个上班。点右侧黄铜铃，西蒙斯就来接班。可以右键小猫，在「交班方式」里选碰爪、对峙或贴贴。想听猫叫和呼噜，勾选「互动音效」。
- **陪你打字**　点桌上的小键盘可以看两只前爪轮流敲击。想在其他应用打字时也触发动作，从右键菜单勾选「跟随全局打字」。隐藏或退出会停用跟随，再次显示或启动时沿用上次选择。
- **桌角互动**　点小猫摸头，点鱼饼干投喂，按住拖动可以挪位置。安静约 20 秒后小猫会打盹。菜单中还可以开启「每 15 分钟自动交班」。
- **找回小猫**　隐藏桌宠或打开「鼠标穿透」后，点击任务栏通知区域的 CatShift 图标（可能收在小箭头里），可以重新显示、挪回右下角或退出。

## 在 Mac 上玩

解压 `CatShift-macOS-arm64.zip`，双击 `CatShift.app`。菜单栏里的猫爪能打开控制菜单。

- **换班**　点右边的黄铜铃铛。信长与西蒙斯交替上桌。首次使用默认轮流演出碰爪、弓背对峙和脸颊贴贴。也可以在「交班方式」里固定喜欢的一种。原版保存过的选择会继续生效。
- **投喂和摸头**　点杯子旁小碟里的鱼饼干，猫会仰头扑接。点猫咪，它会歪头举爪。右键菜单也能投喂。
- **陪你工作**　点小键盘试打，留意左右爪的落点。鼠标移过桌宠窗口时，它会看向你。安静约 20 秒后，猫会收爪、盘尾巴打盹。
- **自动值班和音效**　可以从菜单单独开启「每 15 分钟自动交班」和「互动音效」，两项初始均关闭。手动交班或重新显示桌宠时会重新开始计时。想听两只猫斗嘴，打开「互动音效」，在「交班方式」选「凶凶对峙」，再点铃铛。换成「脸颊贴贴」可以听到短喵和呼噜。「友好碰爪」的铃声里叠着一声轻轻的颤音，摸头会听到短短一段呼噜。
- 桌宠窗口宽 320 点、高 192 点。按住拖动可以挪桌子，右键打开菜单。菜单第一行显示当前值班猫。
- 想让下面的窗口照常接收鼠标点击，从菜单打开「鼠标穿透」。可以随时从菜单栏关掉它。
- 想让猫跟着其他 App 里的打字一起动，从菜单开启「跟随全局打字」，按 macOS 提示授予「输入监控」。首次默认关闭。1.2.1 起，成功开启后会记住选择，重启或重新显示桌宠时，只要系统授权仍有效就恢复跟随。隐藏或退出桌宠会停止监听；从菜单关闭后，下次也保持关闭。旧版没有保存过这个选择，升级后需要首次开启一次。

安装包用本地签名构建，尚未做 Apple 公证。如果 macOS 拦截从压缩包解出的 App，可以用下面的源码构建命令在本机生成自己的版本。

## 自己构建

**Mac 版**　在装了 Xcode 命令行工具的 Apple 芯片 Mac 上，进入此目录并运行 `./scripts/build.sh`。应用和压缩包都生成在 `build/`。可选 `--app-only` 只生成应用。

**Windows 11 x64 版**　在 Mac 或 Windows 上使用 Python 3 和适合构建机的 [llvm-mingw UCRT 工具链](https://github.com/mstorsjo/llvm-mingw/releases)。进入仓库根目录，运行下列命令，工具链目录需要包含 `bin/`。Windows 可将命令中的 `python3` 换成 `py -3`。

```sh
python3 scripts/build_windows.py --toolchain "解压后的工具链目录"
```

成品在 `build/windows-x64/`。脚本在 Windows 上构建时会运行 `CatShift.exe --self-check`，用系统解码器检查内嵌资源。Windows 直接使用仓库内的透明动画帧。如果改了猫咪原画或动作，可在 Mac 上重新导出再构建。

```sh
mkdir -p build
xcrun swiftc -O Sources/{CatArt,StageArt,Choreography}.swift windows/export/main.swift -o build/export-windows-art
build/export-windows-art windows/art
```

### Mac 更新时沿用输入监控授权

默认构建使用临时签名（ad-hoc）。它的签名要求绑定到这一次的构建。即使新旧版本都叫 CatShift、应用标识也相同，重新构建仍可能需要重新授权。

本机长期使用时，可以通过 `security find-identity -v -p codesigning` 查看可用签名身份。用同一个 Apple Development 身份构建日常版本，保留应用标识 `dev.local.catshift`。把实际身份的指纹保存到本仓库的本机 Git 配置一次，以后照常构建。首次从临时签名切换时，预计需要再授权一次。[Apple 关于跨版本识别应用的说明](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements)

```sh
git config --local catshift.signingIdentity '签名身份的实际指纹'
./scripts/build.sh
```

若指定的证书不可用，构建会报错。在同一输出目录更新已有的证书签名版时，构建脚本会在替换前检查新版是否满足旧版的签名要求。需要单次指定签名身份时仍可使用 `CATSHIFT_SIGNING_IDENTITY`。

如果系统里的 CatShift 已开启，新版仍提示缺少权限，可按以下顺序恢复。2026-12-01 已在双猫版 1.2 实机验证。

1. 在「系统设置 → 隐私与安全性 → 输入监控」选中旧 CatShift，点「−」移除这一条。
2. 点「＋」按完整路径选中要运行的新版，开启后选择「退出并重新打开」。
3. 在新版的猫爪菜单勾选「跟随全局打字」，切换到其他应用打几个字，确认猫爪跟着动。系统授权和这个菜单开关分开生效。

## 隐私

- 交班、投喂、音效和待机均在本机执行。Mac 版的眼神跟随使用桌宠窗口收到的鼠标事件。上述互动无需系统输入权限。
- 可选的打字跟随只将按键事件变成一次动画脉冲。应用不取键码、输入文字或修饰键，也不保存按键记录。
- Mac 版启用了 App Sandbox，签名中没有传入或传出网络权限。Windows 版只有开启跟随且桌宠可见时才订阅键盘事件，只使用按下标志触发动画。Windows 在当前用户下保存音效、自动交班、交班方式和跟随开关。两个版本均无联网功能、遥测或自动更新。


## 创作参考

交班时两只猫互相回应的构思来自 [Clack-Clack](https://github.com/Chingyim/Clack-Clack)，键鼠驱动桌宠动作的玩法参考 [BongoCat](https://github.com/ayangweb/BongoCat) 和 [KuroCat](https://github.com/qianyiai/kurocat)。CatShift 的角色、桌面和动作均由本地 Swift 绘制。

对峙时两只猫一高一低地拖长声斗嘴，惊跳时有一声短促的惊叫；贴贴时能听到暹罗猫的短喵、Jupiter 的呼噜和分别时的一声轻颤音；碰爪的铃声里叠着 jsbarrett 家猫的短颤音，摸头的呼噜同样来自 Jupiter。铜铃和咬饼干声是为桌宠合成的。录音作者、原文件和许可见[随包音效署名](Resources/SoundCredits.txt)。仓库已包含成品 WAV。重新剪辑时，将署名所列的两份 WAV 和两个 Freesound HQ MP3 放在同一目录，进入该目录分别运行 `afconvert -f WAVE -d LEI16 815301_685620-hq.mp3 815301_685620-hq.wav` 和 `afconvert -f WAVE -d LEI16@32000 200336_3159560-hq.mp3 200336_3159560-hq.wav`。回到仓库，在有 NumPy 和 SciPy 的 Python 环境中运行 `python3 scripts/make_sounds.py 原始录音目录`。
