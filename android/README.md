# 口袋工具箱 Android 版

极简原生壳：一个 WebView Activity 加载打包进 APK 的 `../index.html`
（构建时复制为 `assets/index.html`，仓库根目录的单文件应用是唯一数据源）。
全部离线运行，不申请联网权限。

- 应用名：口袋工具箱
- 包名：`com.xtx.pockettools`
- minSdk 24（Android 7.0），targetSdk 34
- 支持：JavaScript、DOM storage（localStorage）、文件选择
  （图片压缩的 `<input type="file">`）、blob/data 下载保存到
  应用外部 Downloads 目录、返回键后退

## 构建（不用 Gradle）

需要 JDK 17 和 Android SDK（`platforms;android-34`、`build-tools;34.0.0`）：

```bash
sdkmanager "platforms;android-34" "build-tools;34.0.0"
export ANDROID_SDK_ROOT=/path/to/android-sdk
cd android
./build.sh pocket-tools.apk
```

`build.sh` 依次用 aapt2 编译/链接资源、javac 编译、d8 转 dex、
zipalign 对齐，最后用 debug keystore（`~/.android/debug.keystore`，
不存在时自动生成）通过 apksigner 签名并验证。

注意：debug 签名的 APK 可直接安装测试；正式发布需换自己的发布密钥重新签名，
且换签名后无法覆盖升级 debug 版，需先卸载。
