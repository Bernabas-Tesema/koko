# Run Flutter using Gradle cache on D: (keeps C: from filling up)
$env:GRADLE_USER_HOME = 'D:\gradle-home'
Set-Location $PSScriptRoot
flutter pub get
flutter run
