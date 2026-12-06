procedure Playing;
  
var
  i, j, bIdx, BossDir, BossHP, BossMode, BossTimer, BossX, BossY, bWidth, Freq, 
    HistHead, InvulnTimer, JoyState, KillCnt, SpawnTimer, Step, WaveCount: Byte; 
  IsAlive, IsDiagMove, MoveDown, MoveLeft, MoveRight, MoveUp, PowKeyPressed, 
    PrevPowKey, PrevShotKey, ShotKeyPressed: Boolean;
  dx, dy: Integer;
  
  procedure SpawnExplosion(ex, ey: Byte);
  var
    k: Byte;
  begin
    for k := 0 to MAX_EXPS - 1 do
      if Exps[k].Timer = 0 then
      begin
        Exps[k].x := ex;
        Exps[k].y := ey;
        Exps[k].Timer := 6;
        Exit;
      end;
  end;

  procedure FireBullet(ex, ey: Byte; vx, vy: Integer);
  var
    k: Byte;
  begin
    for k := 0 to MAX_EBULLETS - 1 do
      if not EBullets[k].Active then
      begin
        EBullets[k].Active := True;
        EBullets[k].x := Integer(ex) shl 8;
        EBullets[k].y := Integer(ey) shl 8;
        EBullets[k].vx := vx;
        EBullets[k].vy := vy;
        Exit;
      end;
  end;

  procedure SpawnEnemy(etype, ey: Byte);
  var
    k: Byte;
    distX: Integer;
  begin
    for k := 0 to MAX_ENEMIES - 1 do
      if not Enemies[k].Active then
      begin
        Enemies[k].Active := True;
        Enemies[k].etype := etype;
        Enemies[k].x := PLAY_W - 7;
        Enemies[k].y := ey;
        Enemies[k].Phase := 0;
        case etype of
          ET_METEOR:
            begin
              distX := Integer(PLAY_W - 7) - Positions[0].x;
              if distX < 16 then
                distX := 16;
              Enemies[k].HP := (Integer(Positions[0].y) shl 5) div distX;
              if Enemies[k].HP < 3 then
                Enemies[k].HP := 3;
              if Enemies[k].HP > 24 then
                Enemies[k].HP := 24;
            end;
          ET_TURRET:
            Enemies[k].HP := 3 + Stage;
        else
          Enemies[k].HP := 1;
        end;  
        Exit;
      end;
  end;

  procedure ResetStage;
  var
    k: Byte;
  begin
    Positions[0].x := 8;
    Positions[0].y := 20;
    Last := Positions[0];
    for k := 0 to 31 do
      Hist[k] := Positions[0];
    HistHead := 0;
    FillChar(Bullets, SizeOf(Bullets), INACTIVE);
    FillChar(Enemies, SizeOf(Enemies), 0);
    FillChar(EBullets, SizeOf(EBullets), 0);
    FillChar(Exps, SizeOf(Exps), 0);
    CapActive := False;
    InvulnTimer := 60;
  end;

  procedure HitEnemy(eIdx: Byte);
  begin
    if Enemies[eIdx].etype = ET_METEOR then
      Enemies[eIdx].HP := 0
    else
      Dec(Enemies[eIdx].HP);
    if Enemies[eIdx].HP = 0 then
    begin
      Enemies[eIdx].Active := False;
      SpawnExplosion(Enemies[eIdx].x, Enemies[eIdx].y);
      Score := Score + 10;
      if Score > HiScore then
        HiScore := Score;
      HUDDirty := True;
      Inc(KillCnt);
      if (not CapActive) and ((Enemies[eIdx].etype = ET_TURRET) or
        ((KillCnt mod 40) = 0)) then
      begin
        CapActive := True;
        CapPos.x := Enemies[eIdx].x;
        CapPos.y := Enemies[eIdx].y;
      end;
    end;
  end;

  procedure HitPlayer;
  begin
    if InvulnTimer > 0 then
      Exit;
    SpawnExplosion(Positions[0].x, Positions[0].y);
    if ShieldHP > 0 then
    begin
      Dec(ShieldHP);
      InvulnTimer := 45;
      HUDDirty := True;
      Exit;
    end;
    if Lives > 0 then
    begin
      Dec(Lives);
      OptionCount := 0;
      SpeedLevel := 1;
      WeaponType := WT_NORMAL;
      PowerGauge := Ord(PowerGauge > 0);
      HUDDirty := True;
      if BossMode <> BM_NONE then
      begin
        FillChar(Bullets, SizeOf(Bullets), INACTIVE);
        FillChar(EBullets, SizeOf(EBullets), 0);
        Positions[0].x := 8;
        Positions[0].y := 20;
        InvulnTimer := 60;
      end
      else
        ResetStage;
    end
    else
      IsAlive := False;
  end;

begin
  BossMode    := BM_NONE;
  Lives       := 2;
  OptionCount := 0;
  PowerGauge  := 0;
  Score       := 0;
  ShieldHP    := 0;
  SpawnTimer  := 30;
  SpeedLevel  := 1;
  WaveCount   := 0;
  WeaponType  := WT_NORMAL;
  for i := 0 to 7 do
  begin
    Stars[i].x := (i * 13) mod PLAY_W;
    Stars[i].y := (i * 7 + 3) mod 48;
  end;
  ResetStage;
  FillScreen(clWhite);
  DrawHUD;
  RepaintLCD;
  PrevShotKey := False;
  PrevPowKey := False;
  IsAlive := True;
  Freq := 0;
  while IsAlive do
  begin
    Inc(Freq);
    if InvulnTimer > 0 then
      Dec(InvulnTimer);
      
    { ゲーム領域クリア & 星スクロール }
    FillBox(0, 0, PLAY_W, 47, clWhite);
    for i := 0 to 7 do
    begin
      Step := (i and 1) + 1;
      if (BossMode = BM_NONE) and (WaveCount = 0) and (SpawnTimer > 10) then
        Step := Step * 3;
      if Stars[i].x >= Step then
        Stars[i].x := Stars[i].x - Step
      else
        Stars[i].x := PLAY_W;
      Plot(Stars[i].x, Stars[i].y, clBlack);
    end;

    { キー入力 }
    JoyState := ReadJoystick;
    ScanKeyboard(Keys);
    if (Keys[1] and $80) <> 0 then
      IsAlive := False;

    { パワーアップ }
    PowKeyPressed := ((Keys[2] and $02) <> 0) or ((JoyState and $40) <> 0);
    if PowKeyPressed and (not PrevPowKey) and (PowerGauge > 0) and
      CanSelectPowerUp(PowerGauge) then
    begin
      case PowerGauge of
        1: Inc(SpeedLevel);
        2: WeaponType := WT_DOUBLE;
        3: WeaponType := WT_LASER;
        4: Inc(OptionCount);
        5: ShieldHP := 3;
      end;
      PowerGauge := 0;
      HUDDirty := True;
    end;
    PrevPowKey := PowKeyPressed;

    { 自機移動 }
    MoveDown  := ((Keys[3] and $40) <> 0) or ((JoyState and $04) <> 0);
    MoveUp    := ((Keys[3] and $80) <> 0) or ((JoyState and $02) <> 0);
    MoveRight := ((Keys[4] and $02) <> 0) or ((JoyState and $10) <> 0);
    MoveLeft  := ((Keys[4] and $01) <> 0) or ((JoyState and $08) <> 0);

    IsDiagMove := (MoveUp or MoveDown) and (MoveLeft or MoveRight);
    if not(IsDiagMove and ((Freq and 3) = 0)) then
    begin
      for Step := 1 to SpeedLevel do
      begin
        if MoveDown  and (Positions[0].y < 40) then
          Inc(Positions[0].y);
        if MoveUp    and (Positions[0].y > 0) then
          Dec(Positions[0].y);
        if MoveRight and (Positions[0].x < PLAY_W - 10) then
          Inc(Positions[0].x);
        if MoveLeft  and (Positions[0].x > 0) then
          Dec(Positions[0].x);
      end;
    end;

    { オプション履歴更新＆描画 }
    if (Positions[0].x <> Last.x) or (Positions[0].y <> Last.y) then
    begin
      Hist[HistHead] := Positions[0];
      HistHead := (HistHead + 1) and 31;
      Last := Positions[0];
    end;
    SetPatternAddr(Addr(ptnOption[Odd(Freq)]));
    for i := 1 to OptionCount do
    begin
      Positions[i] := Hist[(HistHead - (i shl 3)) and 31];
      PutSprite(Positions[i].x, Positions[i].y, False);
    end;

    { ショット }
    ShotKeyPressed := ((Keys[3] and $20) <> 0) or ((JoyState and $20) <> 0);
    if ShotKeyPressed and (not PrevShotKey) then
      for i := 0 to OptionCount do
        for bIdx := 0 to 1 do
          if (Bullets[i, bIdx].x = INACTIVE) and
            (Bullets[i, bIdx].dx = INACTIVE) then
          begin
            Bullets[i, bIdx].x := Positions[i].x + 7;
            Bullets[i, bIdx].y := Positions[i].y + 4;
            if (WeaponType = WT_DOUBLE) and (Positions[i].y >= 2) then
            begin
              Bullets[i, bIdx].dx := Positions[i].x + 6;
              Bullets[i, bIdx].dy := Positions[i].y + 2;
            end
            else
              Bullets[i, bIdx].dx := INACTIVE;
            Break;
          end;
    PrevShotKey := ShotKeyPressed;

    { ウェーブ進行 or ボス戦 }
    if BossMode = BM_NONE then
    begin
      if SpawnTimer > 0 then
        Dec(SpawnTimer)
      else if WaveCount >= 10 then
      begin
        BossMode := BM_APPEAR;
        BossX := PLAY_W - 1;
        BossY := 16;
        BossHP := 18 + Stage * 6;
        BossDir := 1;
        BossTimer := 0;
      end
      else
      begin
        Inc(WaveCount);
        case WaveCount and 3 of
         0: begin
              SpawnEnemy(ET_RING,  6);
              SpawnEnemy(ET_RING, 22);
              SpawnEnemy(ET_RING, 36);
              SpawnTimer := 36;
            end;
         1: begin
              SpawnEnemy(ET_WAVE, 18);
              SpawnEnemy(ET_WALKER, 40);
              SpawnTimer := 24;
            end;
         2: begin
              SpawnEnemy(ET_METEOR, 0);
              SpawnTimer := 26;
            end;
         3: begin
              SpawnEnemy(ET_TURRET, 12 + (Freq and 15));
              SpawnEnemy(ET_WALKER, 40);
              SpawnTimer := 44;
            end;
        end;
      end;
    end;

    { 雑魚敵処理 }
    for i := 0 to MAX_ENEMIES - 1 do
      if Enemies[i].Active then
      begin
        case Enemies[i].etype of
          ET_RING:
            begin
              Inc(Enemies[i].Phase);
              if Enemies[i].x >= 2 then
                Dec(Enemies[i].x, 2)
              else
                Enemies[i].Active := False;
            end;
          ET_WAVE:
             begin
              Inc(Enemies[i].Phase);
              if Enemies[i].x >= 1 then
                Dec(Enemies[i].x)
              else
                Enemies[i].Active := False;
              if (Enemies[i].Phase and 16) = 0 then
              begin
                if Enemies[i].y < 39 then
                  Inc(Enemies[i].y);
              end
              else if Enemies[i].y > 1 then
                Dec(Enemies[i].y);
            end;
          ET_METEOR:
            begin
              if Enemies[i].x >= 2 then
                Dec(Enemies[i].x, 2)
              else
                Enemies[i].Active := False;
              Inc(Enemies[i].Phase, Enemies[i].HP);
              if Enemies[i].Phase >= 16 then
              begin
                Dec(Enemies[i].Phase, 16);
                if Enemies[i].y < 47 then
                  Inc(Enemies[i].y)
                else
                  Enemies[i].Active := False;
              end;
            end;
          ET_TURRET:
            begin
              Inc(Enemies[i].Phase);
              if (Enemies[i].Phase and 1) = 0 then
                if Enemies[i].x >= 1 then
                  Dec(Enemies[i].x)
                else
                  Enemies[i].Active := False;
              if (Enemies[i].Phase and 31) = 16 then
              begin
                if Positions[0].y > Enemies[i].y + 6 then
                  dy := 160
                else if Positions[0].y + 6 < Enemies[i].y then
                  dy := -160
                else
                  dy := 0;
                FireBullet(Enemies[i].x, Enemies[i].y + 3,
                  -384 - (Integer(Stage - 1) shl 5), dy);
              end;
            end;
          ET_WALKER:
            begin
              Inc(Enemies[i].Phase);
              if (Enemies[i].Phase and 16) = 0 then
              begin
                if Enemies[i].x >= 1 then
                  Dec(Enemies[i].x)
                else
                  Enemies[i].Active := False;
              end
              else if (Enemies[i].Phase and 15) = 8 then
                FireBullet(Enemies[i].x, Enemies[i].y, -260, -220);
            end;
        end;

        if Enemies[i].Active then
        begin
          if (Enemies[i].etype = ET_WALKER) and ((Enemies[i].Phase and 16) <> 0) then
            SetPatternAddr(Addr(ptnEnemy[ET_WALKER, 0]))
          else
            SetPatternAddr(Addr(ptnEnemy[Enemies[i].etype,
              (Enemies[i].Phase shr 2) mod 3]));
          PutSprite(Enemies[i].x, Enemies[i].y, False);
          if (Abs(Integer(Enemies[i].x) - Positions[0].x) < 6) and
             (Abs(Integer(Enemies[i].y) - Positions[0].y) < 6) then
          begin
            Enemies[i].Active := False;
            HitPlayer;
          end;
        end;
      end;

    { ボス処理 }
    if BossMode <> BM_NONE then
    begin
      Inc(BossTimer);
      case BossMode of
        BM_APPEAR:
          if BossX > PLAY_W - 26 then
            Dec(BossX)
          else
          begin
            BossMode := BM_BATTLE;
            BossTimer := 0;
          end;
        BM_BATTLE:
          begin
            if (BossTimer and 1) = 0 then
            begin
              if BossDir = 1 then
              begin
                if BossY < 30 then
                  Inc(BossY)
                else
                  BossDir := 0;
              end
              else if BossY > 2 then
                Dec(BossY)
              else
                BossDir := 1;
            end;
            if (BossTimer mod (34 - (Stage and 3) * 4)) = 0 then
            begin
{
              if OptionCount = 2 then
              begin
                if Positions[0].y > BossY + 10 then
                  dy := 160
                else if Positions[0].y + 6 < BossY + 4 then
                  dy := -160
                else
                  dy := 0;
              end
              else
                dy := 0;
}
              FireBullet(BossX + 4, BossY + 7, -384, - 140);
              FireBullet(BossX + 4, BossY + 7, -420, 0    );
              FireBullet(BossX + 4, BossY + 7, -384, + 140);
            end;
          end;
        BM_EXPLODE:
          begin
            if (BossTimer and 3) = 0 then
              SpawnExplosion(BossX + (BossTimer and 15), BossY + ((BossTimer shr 1) and 7));
            if BossTimer >= 36 then
            begin
              BossMode := BM_NONE;
              Inc(Stage);
              WaveCount := 0;
              SpawnTimer := 35;
              HUDDirty := True;
            end;
          end;
      end;
      if BossMode in [BM_APPEAR, BM_BATTLE] then
      begin
        for Step := 0 to 5 do
        begin
          SetPatternAddr(Addr(ptnBoss[Step]));
          if Step < 3 then
            PutSprite(BossX + (Step shl 3), BossY, False)
          else
            PutSprite(BossX + ((Step - 3) shl 3), BossY + 8, False);
        end;
        if (Positions[0].x + 7 >= BossX) and (Positions[0].x <= BossX + 23) and
           (Positions[0].y + 6 >= BossY) and (Positions[0].y <= BossY + 15) then
          HitPlayer;
      end;
    end;

    { 自機弾の移動・当たり判定・描画 }
    if WeaponType = WT_LASER then
      bWidth := 18
    else
      bWidth := 2;
    for i := 0 to OptionCount do
      for bIdx := 0 to 1 do
      begin
        if Bullets[i, bIdx].x <> INACTIVE then
        begin
          if WeaponType = WT_LASER then
          begin
            Bullets[i, bIdx].x := Bullets[i, bIdx].x + 7;
            Bullets[i, bIdx].y := Positions[i].y + 4;
          end
          else
            Bullets[i, bIdx].x := Bullets[i, bIdx].x + 4;
          if Bullets[i, bIdx].x > PLAY_W - bWidth then
            Bullets[i, bIdx].x := INACTIVE
          else
          begin
            for j := 0 to MAX_ENEMIES - 1 do
              if Enemies[j].Active then
                if (Bullets[i, bIdx].x + bWidth >= Enemies[j].x    ) and
                   (Bullets[i, bIdx].x          <= Enemies[j].x + 7) and
                   (Bullets[i, bIdx].y          >= Enemies[j].y    ) and
                   (Bullets[i, bIdx].y          <= Enemies[j].y + 7) then
                begin
                  Bullets[i, bIdx].x := INACTIVE;
                  if Enemies[j].etype <> ET_METEOR then
                    HitEnemy(j);
                  Break;
                end;
            if (Bullets[i, bIdx].x < PLAY_W) and (BossMode = BM_BATTLE) then
              if (Bullets[i, bIdx].x + bWidth >= BossX +  8) and
                 (Bullets[i, bIdx].x          <= BossX + 23) and
                 (Bullets[i, bIdx].y          >= BossY     ) and
                 (Bullets[i, bIdx].y          <= BossY + 15) then
              begin
                if (Bullets[i, bIdx].y >= BossY + 4) and
                  (Bullets[i, bIdx].y <= BossY + 11) then
                begin
                  Dec(BossHP);
                  SpawnExplosion(BossX + 9, BossY + 4);
                  if BossHP = 0 then
                  begin
                    BossMode := BM_EXPLODE;
                    BossTimer := 0;
                    FillChar(EBullets, SizeOf(EBullets), 0);
                    Score := Score + Stage * 200;
                    if Score > HiScore then
                      HiScore := Score;
                    HUDDirty := True;
                  end;
                end;
                Bullets[i, bIdx].x := INACTIVE;
              end;
            if Bullets[i, bIdx].x <> INACTIVE then
            begin
              if WeaponType = WT_LASER then
                Draw(Bullets[i, bIdx].x, Bullets[i, bIdx].y,
                  Bullets[i, bIdx].x + 17, Bullets[i, bIdx].y, clBlack)
              else
              begin
                SetPatternAddr(Addr(ptnBullet));
                PutSprite(Bullets[i, bIdx].x, Bullets[i, bIdx].y, False);
              end;
            end;
          end;
        end;
        if Bullets[i, bIdx].dx <> INACTIVE then
        begin
          Bullets[i, bIdx].dx := Bullets[i, bIdx].dx + 3;
          if (Bullets[i, bIdx].dx > PLAY_W - 2) or
            (Bullets[i, bIdx].dy < 2) then
            Bullets[i, bIdx].dx := INACTIVE
          else
          begin
            Dec(Bullets[i, bIdx].dy, 2);
            for j := 0 to MAX_ENEMIES - 1 do
              if Enemies[j].Active then
                if (Bullets[i, bIdx].dx + 1 >= Enemies[j].x    ) and
                   (Bullets[i, bIdx].dx     <= Enemies[j].x + 7) and
                   (Bullets[i, bIdx].dy + 1 >= Enemies[j].y    ) and
                   (Bullets[i, bIdx].dy     <= Enemies[j].y + 7) then
                begin
                  Bullets[i, bIdx].dx := INACTIVE;
                  HitEnemy(j);
                  Break;
                end;
            if (Bullets[i, bIdx].dx <> INACTIVE) and
               (BossMode in [BM_APPEAR, BM_BATTLE]) then
              if (Bullets[i, bIdx].dx + 1 >= BossX     ) and
                 (Bullets[i, bIdx].dx     <= BossX + 23) and
                 (Bullets[i, bIdx].dy + 1 >= BossY     ) and
                 (Bullets[i, bIdx].dy     <= BossY + 15) then
                Bullets[i, bIdx].dx := INACTIVE;
            if Bullets[i, bIdx].dx <> INACTIVE then
            begin
              SetPatternAddr(Addr(ptnDouble));
              PutSprite(Bullets[i, bIdx].dx, Bullets[i, bIdx].dy, False);
            end;
          end;
        end;
      end;

    { パワーカプセル処理 }
    if CapActive then
    begin
      if CapPos.x >= 1 then
        Dec(CapPos.x)
      else
        CapActive := False;
      if CapActive then
      begin
        SetPatternAddr(Addr(ptnCapsule));
        PutSprite(CapPos.x, CapPos.y, False);
        if (Abs(Integer(CapPos.x) - Positions[0].x) < 7) and
           (Abs(Integer(CapPos.y) - Positions[0].y) < 7) then
        begin
          CapActive := False;
          Inc(PowerGauge);
          if PowerGauge > 5 then
            PowerGauge := 1;
          Score := Score + 50;
          if Score > HiScore then
            HiScore := Score;
          HUDDirty := True;
        end;
      end;
    end;

    { 敵弾処理 }
    SetPatternAddr(Addr(ptnEBullet));
    for i := 0 to MAX_EBULLETS - 1 do
      if EBullets[i].Active then
      begin
        EBullets[i].x := EBullets[i].x + EBullets[i].vx;
        EBullets[i].y := EBullets[i].y + EBullets[i].vy;
        dx := EBullets[i].x shr 8;
        dy := EBullets[i].y shr 8;
        if (dx < 0) or (dx > PLAY_W - 2) or (dy < 0) or (dy > 46) then
          EBullets[i].Active := False
        else
        begin
          PutSprite(dx, dy, False);
          if (Abs(dx - (Positions[0].x + 3)) < 3) and
             (Abs(dy - (Positions[0].y + 4)) < 3) then
          begin
            EBullets[i].Active := False;
            HitPlayer;
          end;
        end;
      end;

    { 爆発アニメーション描画 }
    for i := 0 to MAX_EXPS - 1 do
      if Exps[i].Timer > 0 then
      begin
        SetPatternAddr(Addr(ptnExp[(Exps[i].Timer shr 1) and 1]));
        PutSprite(Exps[i].x, Exps[i].y, False);
        Dec(Exps[i].Timer);
      end;

    { 自機描画 }
    if (InvulnTimer = 0) or Odd(Freq) then
    begin
      SetPatternAddr(Addr(ptnPlayer[Odd(Freq)]));
      PutSprite(Positions[0].x, Positions[0].y, False);
      if ShieldHP > 0 then
      begin
        SetPatternAddr(Addr(ptnShield));
        PutSprite(Positions[0].x + 7, Positions[0].y, False);
      end;
    end;

    UpdateLCD(0, 0, PLAY_W, 47);
    if HUDDirty then
      DrawHUD;
    Delay(10);
  end;
end;
