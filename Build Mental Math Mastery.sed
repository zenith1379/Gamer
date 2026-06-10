[Version]
Class=IEXPRESS
SEDVersion=3

[Options]
PackagePurpose=InstallApp
ShowInstallProgramWindow=0
HideExtractAnimation=1
UseLongFileName=1
InsideCompressed=1
CAB_FixedSize=0
CAB_ResvCodeSigning=0
RebootMode=N
InstallPrompt=%InstallPrompt%
DisplayLicense=%DisplayLicense%
FinishMessage=%FinishMessage%
TargetName=%TargetName%
FriendlyName=%FriendlyName%
AppLaunched=%AppLaunched%
PostInstallCmd=<None>
AdminQuietInstCmd=
UserQuietInstCmd=
SourceFiles=SourceFiles

[SourceFiles]
SourceFiles0=%SourcePath%

[SourceFiles0]
index.html=
Launch Mental Math Mastery.ps1=
CLI.md=
README.md=
paddle_ocr_server.py=

[Strings]
InstallPrompt=
DisplayLicense=
FinishMessage=
TargetName=D:\APP tự chế\Calculator\Mental Math Mastery.exe
FriendlyName=Mental Math Mastery
AppLaunched=powershell.exe -NoProfile -ExecutionPolicy Bypass -File "Launch Mental Math Mastery.ps1"
SourcePath=D:\APP tự chế\Calculator\
