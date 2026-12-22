function GameOver: Boolean;
var
  Cnt: Integer;
begin
  { Continue }
  FillScreen(clWhite);
  RepaintLCD;
  GotoXY(4, 1);
  Writeln('SCORE: ', Score:0:0);
  Cnt := 90;
  repeat
    Dec(Cnt);
    GotoXY(3, 3);
    Writeln('[C]ONTINUE? ', Cnt div 10, ' ');
    Delay(100);
    ScanKeyboard(Keys);
  until ((Keys[2] and $04) <> 0) or (Cnt = 0);

  { Game Over }
  GameOver := (Cnt = 0);
  if Cnt = 0 then
  begin
    FillScreen(clWhite);
    RepaintLCD;
    GotoXY(3, 2);
    Writeln('--- GAME OVER ---');
    GotoXY(4, 4);
    Writeln('HI: ', HiScore:0:0);
    Cnt := 25;
    while (not KeyPressed) and (Cnt > 0) do
    begin
      Dec(Cnt);
      Delay(100);
    end;
  end;
end;
