try
    do shell script (quoted form of "/etc/record-screen/helper" & " toggle")
on error messageText
    display dialog messageText with title "Record Screen — Error" buttons {"OK"} default button "OK" with icon stop
end try
