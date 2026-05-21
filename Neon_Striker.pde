import processing.sound.*;

// --- GERENCIAMENTO DE ESTADOS E FLUXO ---
int STATE_MENU = 0, STATE_PLAYING = 1, STATE_PAUSE_HIT = 2;
int STATE_LEVEL_WIN = 3, STATE_GAME_OVER = 4, STATE_GAME_WIN = 5;
int STATE_TUTORIAL = 6, STATE_HIGHSCORE = 7;
int STATE_PAUSED = 8;        
int STATE_SCORE_LOSE = 9;    
int STATE_LEVEL_SELECT = 10; 
int currentState = STATE_MENU;

// --- RESOLUÇÃO VIRTUAL E TELA CHEIA ---
final int GAME_W = 600;
final int GAME_H = 800;
float scaleFactor;
float offsetX, offsetY;
float vMouseX, vMouseY; 

// --- VARIÁVEIS GLOBAIS ---
Player player;
ArrayList<Bullet> bullets;
ArrayList<Bullet> enemyBullets;
ArrayList<Enemy> enemies;
ArrayList<PowerUp> powerUps;
BossEnemy boss; 

int score = 0;
int levelScoreStart = 0; 
int totalHighScore = 0; 
int lives = 3;
int currentLevel = 1;
int maxLevels = 5;

// Temporizadores de Pausa
int levelStartTime = 0;
int levelDuration = 0; 
int hitPauseStartTime = 0;
int pauseTimeElapsed = 0; 

// Mouse e Disparo
boolean isShooting = false;
int lastShotTime = 0;
int fireRate = 200;

// Variáveis Menu Neon
float menuPulse = 0;
float[] starX = new float[40];
float[] starY = new float[40];
float[] starSpeed = new float[40];
boolean starsInitialized = false;

// --- ÁUDIO E FONTES ---
SoundFile bgm, shootSfx, hitSfx, powerupSfx, killSfx, gameOverSfx, winSfx;
PFont arcadeFont; 

void setup() {
  fullScreen();
  
  scaleFactor = min((float)width / GAME_W, (float)height / GAME_H);
  offsetX = (width - (GAME_W * scaleFactor)) / 2.0;
  offsetY = (height - (GAME_H * scaleFactor)) / 2.0;
  
  arcadeFont = createFont("PressStart2P-Regular.ttf", 32); 
  textFont(arcadeFont); 
  
  initGameObjects();
}

void initGameObjects() {
  player = new Player();
  bullets = new ArrayList<Bullet>();
  enemyBullets = new ArrayList<Bullet>();
  enemies = new ArrayList<Enemy>();
  powerUps = new ArrayList<PowerUp>();
  boss = null; 
}

void startLevel(int lvl) {
  currentLevel = lvl;
  initGameObjects();
  levelScoreStart = score; 
  
  levelDuration = 10000 + (lvl * 15000); 
  levelStartTime = millis();
  currentState = STATE_PLAYING;
  
  if (currentLevel == 5) {
    boss = new BossEnemy(GAME_W / 2, 180);
    levelDuration = 120000; 
  }
  
  if (bgm != null && !bgm.isPlaying()) bgm.loop();
}

int getLevelTargetScore(int lvl) {
  switch(lvl) {
    case 1:  return 2500;
    case 2:  return 10000;  
    case 3:  return 20000;  
    case 4:  return 30000; 
    case 5:  return 40000; 
    default: return 0;
  }
}

void draw() {
  vMouseX = (mouseX - offsetX) / scaleFactor;
  vMouseY = (mouseY - offsetY) / scaleFactor;

  background(0); 

  pushMatrix();
  translate(offsetX, offsetY);
  scale(scaleFactor);
  
  fill(10, 10, 25);
  noStroke();
  rectMode(CORNER);
  rect(0, 0, GAME_W, GAME_H);
  
  if (currentState != STATE_PLAYING && currentState != STATE_PAUSE_HIT && currentState != STATE_PAUSED) {
    drawStarBackground();
  }
  
  switch(currentState) {
    case 0: drawMenu(); break;
    case 1: drawPlaying(); break;
    case 2: drawHitPause(); break;
    case 3: drawLevelWin(); break;
    case 4: drawGameOver(); break;
    case 5: drawGameWin(); break;
    case 6: drawTutorial(); break;
    case 7: drawHighscore(); break;
    case 8: drawPausedMenu(); break; 
    case 9: drawScoreLoseScreen(); break; 
    case 10: drawLevelSelect(); break; 
  }
  
  popMatrix(); 
}

// ==============================
// LÓGICA DOS ESTADOS
// ==============================

void drawPlaying() {
  fill(10, 10, 25, 100);
  rectMode(CORNER);
  rect(0, 0, GAME_W, GAME_H);
  
  int elapsedTime = millis() - levelStartTime;
  
  if (elapsedTime >= levelDuration) {
    if (currentLevel == 5 && boss != null && boss.hp > 0) {
      if(bgm != null) bgm.stop();
      currentState = STATE_SCORE_LOSE;
      return;
    }
    
    int target = getLevelTargetScore(currentLevel);
    if (score < target && currentLevel != 5) {
      if(bgm != null) bgm.stop();
      currentState = STATE_SCORE_LOSE;
    } else {
      if (currentLevel == maxLevels) {
        if(winSfx != null) winSfx.play();
        currentState = STATE_GAME_WIN;
      } else {
        if(winSfx != null) winSfx.play();
        currentState = STATE_LEVEL_WIN;
      }
    }
    return;
  }

  // --- SPAWNER DE INIMIGOS ---
  int spawnRate = max(15, 50 - (currentLevel * 5)); 
  if (currentLevel >= 2) {
    spawnRate = 20; 
  }
  
  if (frameCount % spawnRate == 0) {
    float ex = random(40, GAME_W - 40);
    
    if (currentLevel == 1) {
      enemies.add(new SquareEnemy(ex, -30));
    } 
    else if (currentLevel == 2) {
      if (elapsedTime > 15000 && random(1) > 0.5) enemies.add(new TriangleEnemy(ex, -30));
      else enemies.add(new SquareEnemy(ex, -30));
    }
    else if (currentLevel == 3) {
      if (elapsedTime > 15000 && random(1) > 0.5) enemies.add(new TriangleEnemy(ex, -30));
      else enemies.add(new SquareEnemy(ex, -30));
      
      if (elapsedTime > 20000 && random(1) > 0.1) enemies.add(new PentagonEnemy(-30, random(50, 300)));
    }
    else if (currentLevel == 4 || currentLevel == 5) {
      if (random(1) > 0.05) enemies.add(new SquareEnemy(ex, -30));
      if (elapsedTime > 10000 && random(1) > 0.2) enemies.add(new TriangleEnemy(random(40, GAME_W - 40), -30)); 
      if (elapsedTime > 20000 && random(1) > 0.1) enemies.add(new PentagonEnemy(-30, random(50, 300)));
    }
  }

  // --- LÓGICA DO BOSS ---
  if (boss != null) {
    boss.update(elapsedTime);
    boss.display();
    
    for (int j = bullets.size() - 1; j >= 0; j--) {
      Bullet b = bullets.get(j);
      if (dist(b.x, b.y, boss.x, boss.y) < (boss.size / 2) + (b.size / 2)) {
        boss.hp--;
        score += 25; 
        bullets.remove(j);
        
        if (boss.hp <= 0) {
          score += 5000; 
          boss = null;
          if(killSfx != null) killSfx.play();
          if(winSfx != null) winSfx.play();
          currentState = STATE_GAME_WIN; 
          return;
        }
      }
    }
    
    if (dist(player.x, player.y, boss.x, boss.y) < (boss.size / 2) + 10) {
      takeDamage();
    }
  }

  // DISPARO CONTÍNUO DO JOGADOR (ATUALIZAÇÃO 4.0 - NOVOS POWER UPS)
  if (isShooting && millis() - lastShotTime > fireRate) {
    if (player.currentWeapon == 0) {
      // Tiro Normal
      bullets.add(new Bullet(player.x, player.y - 10, 0, -12, color(255, 255, 0)));
    } 
    else if (player.currentWeapon == 1) {
      // 3 Shoots (Paralelos)
      bullets.add(new Bullet(player.x, player.y - 10, 0, -12, color(255, 255, 0)));
      bullets.add(new Bullet(player.x - 15, player.y, 0, -12, color(0, 255, 0)));
      bullets.add(new Bullet(player.x + 15, player.y, 0, -12, color(0, 255, 0)));
    }
    else if (player.currentWeapon == 2) {
      // 3 Directions (N, NE, NW)
      bullets.add(new Bullet(player.x, player.y - 10, 0, -12, color(255, 0, 255)));
      bullets.add(new Bullet(player.x, player.y - 10, 4, -11, color(255, 0, 255)));
      bullets.add(new Bullet(player.x, player.y - 10, -4, -11, color(255, 0, 255)));
    }
    else if (player.currentWeapon == 3) {
      // All Directions (Rosa dos Ventos)
      color cAll = color(0, 255, 255);
      bullets.add(new Bullet(player.x, player.y, 0, -12, cAll));        // N
      bullets.add(new Bullet(player.x, player.y, 8.5, -8.5, cAll));     // NE
      bullets.add(new Bullet(player.x, player.y, 12, 0, cAll));         // E
      bullets.add(new Bullet(player.x, player.y, 8.5, 8.5, cAll));      // SE
      bullets.add(new Bullet(player.x, player.y, 0, 12, cAll));         // S
      bullets.add(new Bullet(player.x, player.y, -8.5, 8.5, cAll));     // SW
      bullets.add(new Bullet(player.x, player.y, -12, 0, cAll));        // W
      bullets.add(new Bullet(player.x, player.y, -8.5, -8.5, cAll));    // NW
    }
    
    if(shootSfx != null) shootSfx.play();
    lastShotTime = millis();
  }

  player.update();
  player.display();
  
  updateBullets(bullets, true);
  updateBullets(enemyBullets, false);
  updatePowerUps();
  updateEnemies();
  drawUI(elapsedTime);
  
  // Botão de Pause redimensionado e ajustado
  drawButton(GAME_W - 40, 35, 50, 40, "II", color(255, 150, 0));
}

void drawHitPause() {
  player.display();
  fill(255, 0, 0, 100);
  rectMode(CORNER);
  rect(0, 0, GAME_W, GAME_H); 
  
  textAlign(CENTER, CENTER);
  fill(255);
  textSize(40);
  text("IMPACTO!", GAME_W/2, GAME_H/2);
  
  if (millis() - hitPauseStartTime > 2000) {
    if (lives <= 0) {
      if(bgm != null) bgm.stop();
      if(gameOverSfx != null) gameOverSfx.play();
      currentState = STATE_GAME_OVER;
    } else {
      score = levelScoreStart; 
      startLevel(currentLevel); 
    }
  }
}

void drawPausedMenu() {
  fill(10, 10, 25, 10);
  rect(0, 0, GAME_W, GAME_H);
  
  textAlign(CENTER, CENTER);
  fill(255, 150, 0);
  textSize(40);
  text("JOGO PAUSADO", GAME_W/2, GAME_H/3);
  
  drawButton(GAME_W/2, GAME_H/2, 220, 50, "CONTINUE", color(0, 255, 0));
  drawButton(GAME_W/2, GAME_H/2 + 80, 220, 50, "MENU", color(255, 0, 0));
}

void drawScoreLoseScreen() {
  textAlign(CENTER, CENTER);
  fill(255, 0, 0);
  textSize(45);
  text("VOCÊ PERDEU", GAME_W/2, GAME_H/3 - 40);
  
  fill(255);
  textSize(16);
  if (currentLevel == 5) {
    text("O Vórtice Hexagonal sobreviveu...", GAME_W/2, GAME_H/2 - 60);
  } else {
    text("Pontos necessários: " + getLevelTargetScore(currentLevel), GAME_W/2, GAME_H/2 - 60);
    text("Seus Pontos: " + score, GAME_W/2, GAME_H/2 - 20);
  }
  
  drawButton(GAME_W/2, GAME_H/2 + 60, 240, 50, "REINICIAR", color(255, 255, 0));
}

// ==============================
// INTERAÇÕES & ATUALIZAÇÕES
// ==============================

void updateBullets(ArrayList<Bullet> list, boolean isPlayerBullet) {
  for (int i = list.size() - 1; i >= 0; i--) {
    Bullet b = list.get(i);
    b.update();
    b.display();
    if (b.isOffScreen()) list.remove(i);
    else if (!isPlayerBullet && dist(b.x, b.y, player.x, player.y) < 10) {
      takeDamage();
      list.remove(i);
    }
  }
}

void updateEnemies() {
  for (int i = enemies.size() - 1; i >= 0; i--) {
    Enemy e = enemies.get(i);
    e.update();
    e.display();
    
    if (e.y > GAME_H + 50) {
      enemies.remove(i);
      continue;
    }
    
    if (dist(player.x, player.y, e.x, e.y) < (e.size / 2) + 10) {
      takeDamage();
      enemies.remove(i);
      continue;
    }

    for (int j = bullets.size() - 1; j >= 0; j--) {
      Bullet b = bullets.get(j);
      if (dist(b.x, b.y, e.x, e.y) < (e.size / 2) + (b.size / 2)) {
        score += e.points;
        spawnPowerUp(e.x, e.y);
        enemies.remove(i);
        bullets.remove(j);
        if(killSfx != null) killSfx.play();
        break;
      }
    }
  }
}

void updatePowerUps() {
  for (int i = powerUps.size() - 1; i >= 0; i--) {
    PowerUp p = powerUps.get(i);
    p.update();
    p.display();
    
    if (p.y > GAME_H) {
      powerUps.remove(i);
    } else if (dist(p.x, p.y, player.x, player.y) < 20) {
      applyPowerUp(p.type);
      if(powerupSfx != null) powerupSfx.play();
      powerUps.remove(i);
    }
  }
}

void takeDamage() {
  if (player.hasShield) {
    player.hasShield = false;
  } else {
    lives--;
    hitPauseStartTime = millis();
    currentState = STATE_PAUSE_HIT;
    if(hitSfx != null) hitSfx.play();
  }
}

// --- TABELA DE PROBABILIDADES (ATUALIZAÇÃO 4.0) ---
void spawnPowerUp(float x, float y) {
  float chance = random(100);
  
  if (currentLevel == 1) return; 
  else if (currentLevel == 2) {
    if (chance < 5) powerUps.add(new PowerUp(x, y, 0));       
    else if (chance < 6) powerUps.add(new PowerUp(x, y, 1));  
  } 
  else if (currentLevel == 3) {
    if (chance < 10) powerUps.add(new PowerUp(x, y, 0)); // 10% (3 Shoots)
    else if (chance < 15) powerUps.add(new PowerUp(x, y, 3)); // 5% (3 Directions)
    else if (chance < 20) powerUps.add(new PowerUp(x, y, 1)); // 5% (Escudo)
    else if (chance < 21 && lives < 3) powerUps.add(new PowerUp(x, y, 2)); // 1% (Vida)
  } 
  else if (currentLevel == 4) {
    if (chance < 15) powerUps.add(new PowerUp(x, y, 0)); // 15% (3 Shoots)
    else if (chance < 23) powerUps.add(new PowerUp(x, y, 3)); // 8% (3 Directions)
    else if (chance < 26) powerUps.add(new PowerUp(x, y, 4)); // 3% (All)
    else if (chance < 36) powerUps.add(new PowerUp(x, y, 1)); // 10% (Escudo)
    else if (chance < 39 && lives < 3) powerUps.add(new PowerUp(x, y, 2)); // 3% (Vida)
  } 
  else if (currentLevel == 5) {
    if (chance < 20) powerUps.add(new PowerUp(x, y, 0)); // 20% (3 Shoots)
    else if (chance < 33) powerUps.add(new PowerUp(x, y, 3)); // 13% (3 Directions)
    else if (chance < 39) powerUps.add(new PowerUp(x, y, 4)); // 6% (All)
    else if (chance < 54) powerUps.add(new PowerUp(x, y, 1)); // 15% (Escudo)
    else if (chance < 62 && lives < 3) powerUps.add(new PowerUp(x, y, 2)); // 8% (Vida)
  }
}

void applyPowerUp(int type) {
  if (type == 0) { player.currentWeapon = 1; player.powerUpEndTime = millis() + 10000; }
  else if (type == 3) { player.currentWeapon = 2; player.powerUpEndTime = millis() + 10000; }
  else if (type == 4) { player.currentWeapon = 3; player.powerUpEndTime = millis() + 10000; }
  else if (type == 1) { player.hasShield = true; } 
  else if (type == 2) { if (lives < 3) lives++; }
}

// ==============================
// MENUS E UI
// ==============================

void drawUI(int elapsedTime) {
  fill(255);
  textSize(14);
  textAlign(LEFT, TOP);
  text("Score: " + score, 20, 20);
  text("Vidas: " + lives, 20, 45);
  
  if (currentLevel != 5) {
    text("Meta: " + getLevelTargetScore(currentLevel), 20, 70);
  } else {
    fill(255, 50, 50);
    text("MATE O CHEFE!", 20, 70);
  }
  
  fill(255);
  textAlign(RIGHT, TOP);
  text("Nível: " + currentLevel, GAME_W - 120, 20); 
  int timeLeft = max(0, (levelDuration - elapsedTime) / 1000);
  text("Tempo: " + timeLeft + "s", GAME_W - 120, 45);
}

void drawStarBackground() {
  if (!starsInitialized) {
    for (int i = 0; i < 40; i++) {
      starX[i] = random(GAME_W);
      starY[i] = random(GAME_H);
      starSpeed[i] = random(0.5, 2.5);
    }
    starsInitialized = true;
  }
  for (int i = 0; i < 40; i++) {
    starY[i] += starSpeed[i];
    if (starY[i] > GAME_H) {
      starY[i] = -10;
      starX[i] = random(GAME_W);
    }
    noStroke();
    fill(0, 255, 255, 50 * starSpeed[i]); 
    ellipse(starX[i], starY[i], 3, 3);
  }
}

// BUG 1 CORRIGIDO: Sombra do Título
void drawMenu() {
  menuPulse += 0.05;
  float pulseSize = sin(menuPulse) * 3;
  textAlign(CENTER, CENTER);
  
  // Sombra Neon (Restaurada)
  fill(0, 255, 255, 30 + sin(menuPulse) * 20);
  textSize(55 + pulseSize);
  text("NEON STRIKE", GAME_W/2 + 2, GAME_H/4 + 2);
  
  // Texto Principal
  fill(0, 255, 255);
  textSize(52 + pulseSize);
  text("NEON STRIKE", GAME_W/2, GAME_H/4);
  
  drawButton(GAME_W/2, GAME_H/2, 200, 50, "JOGAR", color(0, 255, 0));
  drawButton(GAME_W/2, GAME_H/2 + 65, 200, 50, "NÍVEIS", color(255, 100, 255)); 
  drawButton(GAME_W/2, GAME_H/2 + 130, 200, 50, "TUTORIAL", color(255, 255, 0));
  drawButton(GAME_W/2, GAME_H/2 + 195, 200, 50, "PONTUAÇÃO", color(0, 150, 255));
}

void drawLevelSelect() {
  textAlign(CENTER, CENTER);
  fill(255);
  textSize(28);
  text("SELECIONE O NÍVEL", GAME_W/2, GAME_H/4 - 20);
  
  for (int i = 1; i <= 5; i++) {
    float posY = GAME_H/2 - 40 + (i - 1) * 60;
    color btnColor = (i == 5) ? color(255, 50, 50) : color(0, 255, 255);
    drawButton(GAME_W/2, posY, 220, 45, "NÍVEL " + i, btnColor);
  }
  
  drawButton(GAME_W/2, GAME_H - 100, 200, 50, "VOLTAR", color(255, 0, 255));
}

void drawTutorial() {
  textAlign(CENTER, CENTER);
  fill(255);
  textSize(24);
  text("TUTORIAL", GAME_W/2, 80);
  
  pushMatrix();
  translate(GAME_W/2, 220);
  stroke(255); strokeWeight(3); noFill(); rectMode(CENTER);
  rect(0, 0, 80, 120, 20); 
  line(-40, -20, 40, -20); line(0, -20, 0, -60);   
  if (isShooting) fill(0, 255, 255, 150); else fill(0, 255, 255, 50);
  rect(-20, -40, 40, 40, 10); 
  popMatrix();
  
  textSize(14);
  fill(0, 255, 255);
  text("Aperte e segure o botão\nEsquerdo para atirar", GAME_W/2, 350);
  
  player.update();
  player.display();
  
  if (isShooting && millis() - lastShotTime > fireRate) {
    bullets.add(new Bullet(player.x, player.y - 10, 0, -12, color(255, 255, 0)));
    lastShotTime = millis();
  }
  
  for (int i = bullets.size() - 1; i >= 0; i--) {
    Bullet b = bullets.get(i); b.update(); b.display();
    if (b.isOffScreen()) bullets.remove(i);
  }
  drawButton(GAME_W/2, GAME_H - 100, 200, 50, "VOLTAR", color(255, 0, 255));
}

void drawHighscore() {
  textAlign(CENTER, CENTER);
  fill(255);  textSize(28);
  text("RECORDE", GAME_W/2, GAME_H/4);
  
  if (totalHighScore == 0) {
    fill(150); textSize(16);
    text("0 REGISTROS DE PONTUAÇÃO", GAME_W/2, GAME_H/2);
  } else {
    fill(0, 255, 255); textSize(14);
    text("SUA PONTUAÇÃO TOTAL DAS\nPARTIDAS É...", GAME_W/2, GAME_H/2 - 40);
    textSize(32); fill(255);
    text(totalHighScore + " PTS", GAME_W/2, GAME_H/2 + 40);
  }
  drawButton(GAME_W/2, GAME_H - 150, 200, 50, "VOLTAR", color(255, 0, 255));
}

void drawLevelWin() {
  textAlign(CENTER, CENTER);
  fill(0, 255, 0); textSize(32);
  text("VOCÊ VENCEU!", GAME_W/2, GAME_H/3);
  drawButton(GAME_W/2, GAME_H/2 + 50, 200, 50, "PRÓXIMO", color(0, 255, 255));
}

void drawGameOver() {
  textAlign(CENTER, CENTER);
  fill(255, 0, 0); textSize(40);
  text("GAME OVER", GAME_W/2, GAME_H/3 - 50);
  fill(255); textSize(20);
  text("Score Final: " + score, GAME_W/2, GAME_H/3 + 20);
  
  drawButton(GAME_W/2, GAME_H/2 + 30, 250, 50, "REINICIAR", color(255, 0, 0));
  drawButton(GAME_W/2, GAME_H/2 + 100, 250, 50, "MENU", color(150));
}

void drawGameWin() {
  textAlign(CENTER, CENTER);
  fill(255, 255, 0); textSize(32);
  text("PARABÉNS!", GAME_W/2, GAME_H/3 - 40);
  textSize(16);
  text("VOCÊ É UM NEON STRIKER!", GAME_W/2, GAME_H/3 + 10);
  text("Score Final: " + score, GAME_W/2, GAME_H/3 + 60);
  
  drawButton(GAME_W/2, GAME_H/2 + 100, 250, 50, "Voltar ao Menu", color(150));
}

void drawButton(float x, float y, float w, float h, String label, color c) {
  rectMode(CENTER);
  boolean isHovered = checkClick(x, y, w, h);
  
  if (isHovered) {
    w += 12; h += 6;
    stroke(c, 90); strokeWeight(8); fill(c, 55); 
    rect(x, y, w, h, 6);
    stroke(255); strokeWeight(2.5);
    rect(x, y, w, h, 6);
    fill(c); textSize(14); text(label, x, y - 2);
  } else {
    stroke(c, 250); strokeWeight(2); fill(10, 10, 25, 190);
    rect(x, y, w, h, 4);
    fill(c); textSize(12); text(label, x, y - 2);
  }
}

// ==============================
// INPUTS E ATALHOS
// ==============================

boolean checkClick(float x, float y, float w, float h) {
  return (vMouseX > x - w/2 && vMouseX < x + w/2 && vMouseY > y - h/2 && vMouseY < y + h/2);
}

// NOVO: Atalho do Pause no Teclado
void keyPressed() {
  if (key == ESC) key = 0; // Impede que o ESC feche o jogo por padrão
  
  if (key == 'p' || key == 'P' || keyCode == ESC) {
    if (currentState == STATE_PLAYING) {
      pauseTimeElapsed = millis(); 
      if(bgm != null) bgm.pause();
      currentState = STATE_PAUSED;
    } else if (currentState == STATE_PAUSED) {
      int timeSpentInPause = millis() - pauseTimeElapsed;
      levelStartTime += timeSpentInPause; 
      if(bgm != null) bgm.play();
      currentState = STATE_PLAYING;
    }
  }
}

void mousePressed() {
  vMouseX = (mouseX - offsetX) / scaleFactor;
  vMouseY = (mouseY - offsetY) / scaleFactor;
  
  // BUG 2 CORRIGIDO: Agora o jogador consegue atirar tanto na partida quanto no Tutorial
  if (currentState == STATE_PLAYING || currentState == STATE_TUTORIAL) {
    isShooting = true;
  }
  
  if (currentState == STATE_PLAYING) {
    // BUG 3 CORRIGIDO: Botão de Pause redimensionado e reposicionado (agora usa "II")
    if (checkClick(GAME_W - 40, 35, 50, 40)) {
      pauseTimeElapsed = millis(); 
      if(bgm != null) bgm.pause();
      currentState = STATE_PAUSED;
      return;
    }
  } 
  else if (currentState == STATE_PAUSED) {
    if (checkClick(GAME_W/2, GAME_H/2, 220, 50)) { 
      int timeSpentInPause = millis() - pauseTimeElapsed;
      levelStartTime += timeSpentInPause; 
      if(bgm != null) bgm.play();
      currentState = STATE_PLAYING;
    }
    if (checkClick(GAME_W/2, GAME_H/2 + 80, 220, 50)) { 
      totalHighScore += score;
      currentState = STATE_MENU;
    }
  }
  else if (currentState == STATE_SCORE_LOSE) {
    if (checkClick(GAME_W/2, GAME_H/2 + 60, 240, 50)) { 
      score = levelScoreStart; 
      lives = 3;
      startLevel(currentLevel);
    }
  }
  else if (currentState == STATE_MENU) {
    if (checkClick(GAME_W/2, GAME_H/2, 200, 50)) { lives = 3; score = 0; startLevel(1); }
    if (checkClick(GAME_W/2, GAME_H/2 + 65, 200, 50)) currentState = STATE_LEVEL_SELECT; 
    if (checkClick(GAME_W/2, GAME_H/2 + 130, 200, 50)) currentState = STATE_TUTORIAL;
    if (checkClick(GAME_W/2, GAME_H/2 + 195, 200, 50)) currentState = STATE_HIGHSCORE;
  } 
  else if (currentState == STATE_LEVEL_SELECT) {
    for (int i = 1; i <= 5; i++) {
      float posY = GAME_H/2 - 40 + (i - 1) * 60;
      if (checkClick(GAME_W/2, posY, 220, 45)) {
        lives = 3; 
        score = 0; 
        startLevel(i); 
      }
    }
    if (checkClick(GAME_W/2, GAME_H - 100, 200, 50)) {
      currentState = STATE_MENU; 
    }
  }
  else if (currentState == STATE_TUTORIAL) {
    if (checkClick(GAME_W/2, GAME_H - 100, 200, 50)) currentState = STATE_MENU;
  }
  else if (currentState == STATE_HIGHSCORE) {
    if (checkClick(GAME_W/2, GAME_H - 150, 200, 50)) currentState = STATE_MENU;
  }
  else if (currentState == STATE_LEVEL_WIN) {
    if (checkClick(GAME_W/2, GAME_H/2 + 50, 200, 50)) startLevel(currentLevel + 1);
  } 
  else if (currentState == STATE_GAME_OVER) {
    if (checkClick(GAME_W/2, GAME_H/2 + 30, 250, 50)) {
      totalHighScore += score; lives = 3; score = 0; startLevel(1);
    }
    if (checkClick(GAME_W/2, GAME_H/2 + 100, 250, 50)) {
      totalHighScore += score; currentState = STATE_MENU;
    }
  } 
  else if (currentState == STATE_GAME_WIN) {
    if (checkClick(GAME_W/2, GAME_H/2 + 100, 250, 50)) {
      totalHighScore += score; currentState = STATE_MENU;
    }
  }
}

void mouseReleased() {
  isShooting = false;
}

// ==============================
// CLASSES
// ==============================

class BossEnemy {
  float x, y, size = 150;
  int hp = 100;    
  int maxHp = 100;
  float speedX = 2;
  int direction = 1;

  int lastShotTime = 0;
  int lastShockwaveTime = 0;
  int lastSummonTime = 0;

  boolean shockwaveActive = false;
  float shockwaveRadius = 0;

  BossEnemy(float startX, float startY) {
    x = startX;
    y = startY;
  }

  void update(int elapsedTime) {
    x += speedX * direction;
    if (x < size/2 + 20 || x > GAME_W - size/2 - 20) {
      direction *= -1;
    }

    boolean phase2 = hp < maxHp / 2; 

    int shootCooldown = phase2 ? 800 : 1200;
    int shockwaveCooldown = 10000;
    int summonCooldown = phase2 ? 8000 : 15000;
    int currentTime = millis();

    if (currentTime - lastShotTime > shootCooldown) {
      enemyBullets.add(new Bullet(x, y + 40, 7, color(255, 0, 0)));
      enemyBullets.add(new Bullet(x - 40, y + 20, 6, color(255, 100, 0)));
      enemyBullets.add(new Bullet(x + 40, y + 20, 6, color(255, 100, 0)));
      lastShotTime = currentTime;
    }

    if (currentTime - lastShockwaveTime > shockwaveCooldown) {
      shockwaveActive = true;
      shockwaveRadius = size / 2;
      lastShockwaveTime = currentTime;
    }

    if (shockwaveActive) {
      shockwaveRadius += 10; 
      
      for (int i = bullets.size() - 1; i >= 0; i--) {
        Bullet b = bullets.get(i);
        float d = dist(x, y, b.x, b.y);
        if (abs(d - shockwaveRadius) < 15) {
          bullets.remove(i);
        }
      }
      if (shockwaveRadius > GAME_W) { 
        shockwaveActive = false;
      }
    }

    if (currentTime - lastSummonTime > summonCooldown) {
      enemies.add(new TriangleEnemy(random(40, GAME_W - 40), -30));
      enemies.add(new SquareEnemy(random(40, GAME_W - 40), -30));
      if (phase2) enemies.add(new PentagonEnemy(-30, random(50, 200)));
      lastSummonTime = currentTime;
    }
  }

  void display() {
    if (shockwaveActive) {
      stroke(255, 50, 50, 150);
      strokeWeight(12);
      noFill();
      ellipse(x, y, shockwaveRadius * 2, shockwaveRadius * 2);
    }

    pushMatrix();
    translate(x, y);
    rotate(frameCount * 0.02); 

    stroke(255, 0, 0, 150);
    strokeWeight(14);
    noFill();
    drawHexagon(0, 0, size / 2);

    stroke(255, 50, 50);
    strokeWeight(4);
    drawHexagon(0, 0, size / 2);

    fill(255, 0, 0, 100 + sin(frameCount * 0.1) * 100);
    noStroke();
    ellipse(0, 0, size/3, size/3);
    popMatrix();

    fill(50, 10, 10);
    rectMode(CORNER);
    rect(GAME_W/2 - 150, 80, 300, 20); 
    
    fill(255, 0, 0);
    float hpWidth = map(hp, 0, maxHp, 0, 300); 
    rect(GAME_W/2 - 150, 80, hpWidth, 20);

    fill(255);
    textSize(12);
    textAlign(CENTER, CENTER);
    text("VÓRTICE HEXAGONAL", GAME_W/2, 65);
  }

  void drawHexagon(float hx, float hy, float radius) {
    beginShape();
    for (int i = 0; i < 6; i++) {
      float angle = TWO_PI / 6 * i;
      vertex(hx + cos(angle) * radius, hy + sin(angle) * radius);
    }
    endShape(CLOSE);
  }
}

class Player {
  float x, y;
  boolean hasShield = false;
  int currentWeapon = 0; // NOVO: 0 (Normal), 1 (3 Shoots), 2 (3 Directions), 3 (All Directions)
  int powerUpEndTime = 0;
  
  void update() {
    x = lerp(x, vMouseX, 0.2);
    y = lerp(y, vMouseY, 0.2);
    x = constrain(x, 15, GAME_W - 15);
    y = constrain(y, 20, GAME_H - 20);
    
    // Perde o poder quando o tempo acaba
    if (currentWeapon > 0 && millis() > powerUpEndTime) currentWeapon = 0;
  }
  
  void display() {
    if (hasShield) {
      stroke(0, 150, 255, 150); strokeWeight(4); noFill(); ellipse(x, y, 60, 60);
    }
    
    stroke(0, 255, 255, 100); strokeWeight(8); drawShip();
    
    // Muda a cor da nave dependendo do poder ativo
    if (currentWeapon == 1) stroke(0, 255, 0);       // Verde para 3 Shoots
    else if (currentWeapon == 2) stroke(255, 0, 255); // Roxo para 3 Directions
    else if (currentWeapon == 3) stroke(255, 255, 255); // Branco para All Directions
    else stroke(0, 255, 255);                        // Azul base

    strokeWeight(2); fill(10, 10, 25); drawShip();
    fill(255); noStroke(); ellipse(x, y, 6, 6);
  }
  
  void drawShip() {
    triangle(x, y - 20, x - 15, y + 10, x + 15, y + 10);
  }
}

// NOVO: Física de Balas hibrida (X e Y)
class Bullet {
  float x, y, speedX, speedY, size = 8;
  color c;
  
  // Construtor Antigo (Compatibilidade para inimigos)
  Bullet(float startX, float startY, float s, color col) {
    x = startX; y = startY; speedX = 0; speedY = s; c = col;
  }
  
  // Novo Construtor (Para os power-ups de direção)
  Bullet(float startX, float startY, float sx, float sy, color col) {
    x = startX; y = startY; speedX = sx; speedY = sy; c = col;
  }
  
  void update() { 
    x += speedX;
    y += speedY; 
  }
  
  void display() {
    float tailScale = 1.5;
    float tailX = x - speedX * tailScale;
    float tailY = y - speedY * tailScale;
    
    stroke(c, 150); strokeWeight(6); line(x, y, tailX, tailY);
    stroke(255); strokeWeight(2); line(x, y, tailX, tailY);
  }
  
  boolean isOffScreen() { return y < -20 || y > GAME_H + 20 || x < -20 || x > GAME_W + 20; }
}

class PowerUp {
  float x, y, size = 20;
  int type; 
  
  PowerUp(float startX, float startY, int t) {
    x = startX; y = startY; type = t;
  }
  
  void update() { y += 2; }
  
  void display() {
    pushMatrix(); translate(x, y);
    
    if (type == 0) { stroke(0, 255, 0); fill(0, 255, 0, 100); }        // 3 Shoots
    else if (type == 1) { stroke(0, 150, 255); fill(0, 150, 255, 100); } // Shield
    else if (type == 2) { stroke(255, 0, 0); fill(255, 0, 0, 100); }     // Vida
    else if (type == 3) { stroke(255, 0, 255); fill(255, 0, 255, 100); } // 3 Directions
    else if (type == 4) { stroke(255, 255, 255); fill(255, 255, 255, 100); } // All Directions
    
    strokeWeight(2); ellipse(0, 0, size, size);
    fill(255); textSize(10); textAlign(CENTER, CENTER);
    
    if (type == 0) text("W", 0, -1);
    else if (type == 1) text("S", 0, -1);
    else if (type == 2) text("+", 0, -1);
    else if (type == 3) text("Y", 0, -1);  // Ícone visual para 3 Directions
    else if (type == 4) text("*", 0, -1);  // Ícone visual para Todas Direções
    popMatrix();
  }
}

abstract class Enemy {
  float x, y, size = 30;
  int points;
  abstract void update();
  abstract void display();
}

class SquareEnemy extends Enemy {
  float speed = 3;
  float initialX;
  
  SquareEnemy(float sx, float sy) {
    x = sx; y = sy; initialX = sx; points = 100;
    
    if (currentLevel == 3) {
      speed += 2 * 0.5; 
    } 
    else if (currentLevel == 4 || currentLevel == 5) {
      speed = 5.5; 
    } 
    else {
      speed += currentLevel * 0.5;
    }
  }
  
  void update() {
    y += speed;
    x = initialX + sin(frameCount * 0.05) * 50; 
  }
  
  void display() {
    pushMatrix(); translate(x, y); rotate(frameCount * 0.05);
    stroke(255, 0, 255, 100); strokeWeight(8); noFill(); rectMode(CENTER); rect(0, 0, size, size);
    stroke(255, 0, 255); strokeWeight(2); rect(0, 0, size, size);
    popMatrix();
  }
}

class TriangleEnemy extends Enemy {
  float speed = 2;
  int shotInterval = 90; 
  
  TriangleEnemy(float sx, float sy) {
    x = sx; y = sy; points = 150;
    
    int speedLevel = (currentLevel >= 3) ? 2 : currentLevel;
    speed += speedLevel * 0.3;
    
    if (currentLevel >= 2) {
      shotInterval = 50; 
    }
  }
  
  void update() {
    y += speed;
    if (frameCount % shotInterval == 0) enemyBullets.add(new Bullet(x, y + 10, 6, color(255, 100, 0)));
  }
  
  void display() {
    pushMatrix(); translate(x, y); rotate(PI);
    stroke(255, 100, 0, 100); strokeWeight(8); noFill(); triangle(0, -15, -15, 15, 15, 15);
    stroke(255, 100, 0); strokeWeight(2); triangle(0, -15, -15, 15, 15, 15);
    popMatrix();
  }
}

class PentagonEnemy extends Enemy {
  float speedX = 8;
  float speedY = 2.5;
  
  PentagonEnemy(float sx, float sy) {
    x = sx < GAME_W/2 ? 0 : GAME_W; y = sy; points = 200;
    speedX += currentLevel * 0.5;
  }
  
  void update() {
    y += speedY; x += speedX;
    if (x <= 0 || x >= GAME_W) speedX *= -1;
  }
  
  void display() {
    pushMatrix(); translate(x, y); rotate(frameCount * 0.1);
    stroke(255, 0, 0, 100); strokeWeight(8); noFill();
    beginShape();
    for (int i = 0; i < 5; i++) {
      float angle = TWO_PI / 5 * i - HALF_PI;
      vertex(cos(angle) * (size/2), sin(angle) * (size/2));
    }
    endShape(CLOSE);
    stroke(255, 0, 0); strokeWeight(2);
    beginShape();
    for (int i = 0; i < 5; i++) {
      float angle = TWO_PI / 5 * i - HALF_PI;
      vertex(cos(angle) * (size/2), sin(angle) * (size/2));
    }
    endShape(CLOSE);
    popMatrix();
  }
}
