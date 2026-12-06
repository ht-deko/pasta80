{ SHOOTING DEMO G850 }
program Shoot;
{$U+}
{$M 128}
{$i shoot_graph.pas}

type
  TBullet = record
    x, y: Byte;
    dx, dy: Byte;
  end;

  TEBullet = record
    Active: Boolean;
    x, y: Integer;
    vx, vy: Integer;
  end;

  TEnemy = record
    Active: Boolean;
    EType: Byte;
    x, y: Byte;
    HP: Byte;
    Phase: Byte;
  end;

  TExplosion = record
    Timer: Byte;
    x, y: Byte;
  end;

  TPosition = record
    x, y: Byte;
  end;
 
const
  { ボス状態 }
  BM_NONE    = 0;
  BM_APPEAR  = 1;
  BM_BATTLE  = 2;
  BM_EXPLODE = 3;

  { 敵種別 }
  ET_RING   = 0;
  ET_WAVE   = 1;
  ET_METEOR = 2;
  ET_TURRET = 3;
  ET_WALKER = 4;

  { 武器種別 }
  WT_NORMAL = 0;
  WT_DOUBLE = 1;
  WT_LASER  = 2;

  { その他 }
  INACTIVE = 255;
  PLAY_W = 97;
  MAX_ENEMIES = 8;
  MAX_EBULLETS = 8;
  MAX_EXPS = 4;

  { 自機 }
  ptnPlayer: array [Boolean] of TPattern = 
  (
    ($10, $74, $38, $38, $30, $30, $10, $10), 
    ($00, $64, $38, $38, $30, $30, $10, $10)
  );

  { オプション }
  ptnOption: array [Boolean] of TPattern = 
  (
    ($00, $00, $18, $3C, $3C, $3C, $18, $00), 
    ($00, $00, $00, $18, $18, $18, $00, $00)
  );

  { シールド }
  ptnShield: TPattern  = ($44, $28, $54, $00, $00, $00, $00, $00);

  { 通常弾 }
  ptnBullet: TPattern  = ($01, $01, $00, $00, $00, $00, $00, $00);

  { DOUBLE 弾 }
  ptnDouble: TPattern  = ($02, $01, $00, $00, $00, $00, $00, $00);
  
  { カプセル }
  ptnCapsule: TPattern = ($99, $7E, $42, $5A, $5A, $42, $7E, $99);
  
  { 敵 }
  ptnEnemy: array [0..4, 0..2] of TPattern = 
  (
    { etRing: 編隊 }
    (
      ($3C, $7E, $66, $C3, $C3, $66, $7E, $3C), 
      ($18, $3C, $3C, $24, $24, $3C, $3C, $18), 
      ($10, $38, $38, $38, $38, $38, $38, $10)
    ),
    { etWave: サインカーブ }
    (
      ($18, $3C, $7E, $DB, $DB, $66, $42, $81), 
      ($18, $3C, $7E, $DB, $7E, $3C, $18, $00),
      ($18, $3C, $7E, $DB, $5A, $24, $00, $00)
    ),
    { etMeteor: 隕石 }
    (
      ($18, $34, $62, $76, $FC, $FC, $78, $30), 
      ($18, $34, $62, $76, $FC, $FC, $78, $30), 
      ($18, $34, $62, $76, $FC, $FC, $78, $30)
    ),
    { etTurret: 砲台 }
    (
      ($18, $18, $7E, $FB, $D9, $9B, $C7, $FF), 
      ($18, $18, $7E, $DB, $DB, $DB, $C3, $FF), 
      ($18, $18, $7E, $DF, $9B, $D9, $E3, $FF)  
{    
      ($18, $99, $FF, $FB, $D9, $9B, $C7, $7E), 
      ($18, $99, $FF, $DB, $DB, $DB, $C3, $7E), 
      ($18, $99, $FF, $DF, $9B, $D9, $E3, $7E)  
}
    ),
    { etWalker: 歩行 }
    (
      ($00, $8C, $5E, $3A, $3E, $5E, $8C, $00), 
      ($00, $4C, $9E, $3A, $7E, $9E, $4C, $00), 
      ($00, $0C, $DE, $3A, $3E, $DE, $0C, $00)
    )
  );

  { ボス (24x16) }
  ptnBoss: array [0..5] of TPattern = 
  (
    ($20, $60, $D0, $50, $C8, $48, $C4, $4E), { [0] 左上 }
    ($AE, $D1, $69, $AB, $AB, $69, $C9, $A9), { [1] 中上 }
    ($A5, $AA, $55, $89, $B6, $28, $6C, $A4), { [2] 右上 }
    ($04, $06, $0B, $0A, $13, $12, $23, $72), { [3] 左下 }
    ($75, $8B, $96, $D5, $D5, $96, $93, $95), { [4] 中下 }
    ($A5, $55, $AA, $91, $6D, $14, $36, $25)  { [5] 右下 }
  );

  { 敵弾 }
  ptnEBullet: TPattern = ($03, $03, $00, $00, $00, $00, $00, $00);
  
  { 爆発 } 
  ptnExp: array [0..1] of TPattern = 
  (
    ($00, $24, $18, $5A, $5A, $18, $24, $00), 
    ($81, $42, $24, $18, $18, $24, $42, $81)
  );

  { 数字フォント }
  MiniDigits: array [0..9, 0..2] of Byte = 
  (
    ($1F, $11, $1F), ($00, $1F, $00), ($1D, $15, $17), ($15, $15, $1F), 
    ($07, $04, $1F), ($17, $15, $1D), ($1F, $15, $1D), ($01, $01, $1F), 
    ($1F, $15, $1F), ($17, $15, $1F)
  );

  { 文字フォント }
  { 0:'-' 1:'A' 2:'B' 3:'D' 4:'E' 5:'H' 6:'I' 7:'L' 8:'N' 9:'O' 10:'P' 11:'R' 12:'S' 13:'T' 14:'U' }
  MiniChars: array [0..14, 0..2] of Byte = 
  (
    ($04, $04, $04), {  0: - }
    ($1E, $05, $1E), {  1: A }
    ($1F, $15, $0A), {  2: B }
    ($1F, $11, $0E), {  3: D }
    ($1F, $15, $11), {  4: E }
    ($1F, $04, $1F), {  5: H }
    ($11, $1F, $11), {  6: I }
    ($1F, $10, $10), {  7: L }
    ($1F, $06, $1F), {  8: N }
    ($0E, $11, $0E), {  9: O }
    ($1F, $05, $02), { 10: P }
    ($1F, $0D, $12), { 11: R }
    ($12, $15, $09), { 12: S }
    ($01, $1F, $01), { 13: T }
    ($0F, $10, $0F)  { 14: U }
  );

  { パワーアップゲージ状態 }
  ptnGauge: array[0..3] of TPattern =
  (
    ($11, $11, $11, $11, $11, $11, $11, $11), { 0: 選択可能・非選択 }
    ($1F, $1F, $1F, $1F, $1F, $1F, $1F, $1F), { 1: 選択可能・選択中 }
    ($11, $0A, $0A, $04, $04, $0A, $0A, $11), { 2: 選択不可・非選択 }
    ($1F, $11, $11, $11, $11, $11, $11, $1F)  { 3: 選択不可・選択中 }
  );
  
  { ゲージラベル: 15 = 空白(描画なし) }
  GaugeLabels: array [0..5, 0..6] of Byte = 
  (
    ( 0,  0,  0,  0,  0,  0,  0), { 0: ------- }
    (12, 10,  4,  4,  3, 14, 10), { 1: SPEEDUP }
    ( 3,  9, 14,  2,  7,  4, 15), { 2: DOUBLE  }
    ( 7,  1, 12,  4, 11, 15, 15), { 3: LASER   }
    ( 9, 10, 13,  6,  9,  8, 15), { 4: OPTION  }
    (12,  5,  6,  4,  7,  3, 15)  { 5: SHIELD  }
  );
 
var
  Bullets: array [0..2, 0..1] of TBullet;
  CapActive, HUDDirty: Boolean;
  CapPos, Last: TPosition;
  EBullets: array [0..7] of TEBullet;
  Enemies: array [0..7] of TEnemy;
  Exps: array [0..3] of TExplosion;
  Hist: array [0..31] of TPosition;
  Keys: TKeyArray;
  Lives, OptionCount, PowerGauge, ShieldHP, SpeedLevel, Stage, WeaponType: Byte;  
  Positions: array [0..2] of TPosition;
  Score, HiScore: Integer;
  Stars: array [0..7] of TPosition;

procedure DrawMiniGlyph(x, y, c0, c1, c2: Byte);
var
  col, b: Byte;
begin
  for col := 0 to 2 do
  begin
    case col of
      0: b := c0;
      1: b := c1;
      2: b := c2;
    end;
    if (b and $01) <> 0 then
      Plot(x + col, y, clBlack)
    else
      Plot(x + col, y, clWhite);
    if (b and $02) <> 0 then
      Plot(x + col, y + 1, clBlack)
    else
      Plot(x + col, y + 1, clWhite);
    if (b and $04) <> 0 then
      Plot(x + col, y + 2, clBlack)
    else
      Plot(x + col, y + 2, clWhite);
    if (b and $08) <> 0 then
      Plot(x + col, y + 3, clBlack)
    else
      Plot(x + col, y + 3, clWhite);
    if (b and $10) <> 0 then
      Plot(x + col, y + 4, clBlack)
    else
      Plot(x + col, y + 4, clWhite);
  end;
end;

procedure DrawGaugeLabel(x, y, idx: Byte);
var
  i, ch: Byte;
begin
  for i := 0 to 6 do
  begin
    ch := GaugeLabels[idx, i];
    if ch < 15 then
      DrawMiniGlyph(x + i * 4, y, MiniChars[ch, 0], MiniChars[ch, 1],
        MiniChars[ch, 2]);
  end;
end;

procedure DrawMiniNum(x, y: Byte; val: Integer; digits: Byte);
var
  i, d, cx: Byte;
begin
  cx := x + (digits - 1) * 4;
  for i := 1 to digits do
  begin
    d := val mod 10;
    val := val div 10;
    DrawMiniGlyph(cx, y, MiniDigits[d, 0], MiniDigits[d, 1], MiniDigits[d, 2]);
    if cx >= 4 then
      cx := cx - 4;
  end;
end;

function CanSelectPowerUp(slot: Byte): Boolean;
begin
  case slot of
    1: CanSelectPowerUp := (SpeedLevel < 3);
    2: CanSelectPowerUp := (WeaponType <> WT_DOUBLE);
    3: CanSelectPowerUp := (WeaponType <> WT_LASER);
    4: CanSelectPowerUp := (OptionCount < 2);
    5: CanSelectPowerUp := (ShieldHP = 0);
  else
    CanSelectPowerUp := False;
  end;
end;

procedure DrawHUD;
var
  i, idx: Byte;
begin
  FillBox(99, 0, 143, 47, clWhite);
  Draw(98, 0, 98, 47, clBlack);
  DrawMiniNum(100,  4, HiScore, 8);
  DrawMiniNum(112, 12, Score  , 8);
  for i := 1 to 5 do
  begin
    idx := 0;
    if not CanSelectPowerUp(i) then 
      Inc(idx, 2);
    if PowerGauge = i then 
      Inc(idx, 1);
    SetPatternAddr(Addr(ptnGauge[idx]));
    PutSprite(100 + (i - 1) * 9, 24, False);
  end;
  DrawMiniGlyph(104, 32, $1F, $11, $11);
  DrawGaugeLabel(108, 32, PowerGauge);
  DrawMiniGlyph(136, 32, $11, $11, $1F);
  for i := 0 to 2 do
    if i < Lives then
      FillBox(101 + i * 7, 41, 105 + i * 7, 45, clBlack);
  DrawMiniNum(133, 41, Stage, 2);
  UpdateLCD(98, 0, 143, 47);
  HUDDirty := False;
end;

{$I Shoot_Title.pas}
{$I Shoot_Playing.pas}
{$I Shoot_GameOver.pas}

begin
  InitJoystick;
  HiScore := 1000;
  FillScreen(clWhite);
  RepaintLCD;
  while True do
  begin
    Title;
    Stage := 1;
    repeat
      Playing;
    until GameOver;
  end;
end.
