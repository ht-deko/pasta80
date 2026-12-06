procedure Title;
begin
  { Title }
  FillScreen(clWhite);
  RepaintLCD;
  GotoXY(2, 1);
  Writeln('SHOOTING DEMO G850');
  GotoXY(3, 3);
  Writeln('[SPC]SHOT [X]POW');
  GotoXY(4, 4);
  Write('PRESS SHOT KEY');
  repeat
    ScanKeyboard(Keys);
    Delay(20);
  until ((Keys[3] and $20) <> 0) or ((ReadJoystick and $20) <> 0);
  repeat
    ScanKeyboard(Keys);
    Delay(20);
  until ((Keys[3] and $20) = 0) and ((ReadJoystick and $20) = 0);
end;
