on launchScript()
	set appPOSIX to POSIX path of (path to me)
	if text -1 of appPOSIX is not "/" then set appPOSIX to appPOSIX & "/"
	return quoted form of (appPOSIX & "Contents/Resources/launch.sh")
end launchScript

on run
	try
		do shell script launchScript() & " start"
	on error errMsg
		display alert "My Deck 無法啟動" message errMsg as warning
	end try
end run

on reopen
	try
		do shell script "/usr/bin/open " & quoted form of "http://localhost:5173/"
	end try
end reopen

on quit
	try
		do shell script launchScript() & " stop"
	end try
	continue quit
end quit
