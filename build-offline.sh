set -e
xcodegen generate
xcodebuild -project Yapboard.xcodeproj -scheme Yapboard -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath "$PWD/dd" -jobs 4 CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO MARKETING_VERSION=1.0.1 CURRENT_PROJECT_VERSION=1228 build >build.log 2>&1
mkdir -p build/Payload
app=build/Payload/Yapboard.app
ditto dd/Build/Products/Release-iphoneos/Yapboard.app "$app"
test -d "$app/PlugIns/YapboardKeyboard.appex"
ditto SpeechModels "$app/SpeechModels"
cd build
zip -qyr -1 CC-Yapboard-Offline.ipa Payload
unzip -tq CC-Yapboard-Offline.ipa
