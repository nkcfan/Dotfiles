Set oShell = CreateObject ("Wscript.Shell")
Dim pageant
pageant = oShell.ExpandEnvironmentStrings("%ProgramFiles%\PuTTY\pageant.exe")
If CreateObject("Scripting.FileSystemObject").FileExists(pageant) Then
    oShell.Run """" & pageant & """", 1, false
End If
