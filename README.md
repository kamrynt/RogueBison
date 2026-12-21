
**Rogue Bison**  
**A procedurally generated roguelike adventure celebrating HBCU culture, pride, and legacy.**  

---

## **Table of Contents**  
1. [About the Project](#about-the-project)  
2. [Features](#features)  
3. [Getting Started](#getting-started)  
	- [Prerequisites](#prerequisites)  
	- [Installation](#installation)  
4. [Technologies Used](#technologies-used)  
5. [Game Design Overview](#game-design-overview)  
6. [Contributing](#contributing)  
7. [License](#license)  
8. [Contact](#contact)  

---

## **About the Project**  
**Rogue Bison** is a vibrant 2D roguelike adventure inspired by Howard University and HBCU culture. Players take on the role of Madison, a freshman at Howard, as they battle rival mascots, explore iconic campus-inspired locations, and reclaim the MEAC trophy to restore Howard's pride as "The Real HU."

### **Key Highlights**  
- Procedurally generated levels based on HBCU campuses.  
- AI-driven enemies and bosses that adapt to player strategies.  
- Meaningful narrative choices that impact gameplay and story progression.  
- Unique mechanics, including a Bison companion with upgradeable abilities.  

Rogue Bison is more than a game—it’s a celebration of legacy, community, and excellence.

---

## **Features**  
- **Dynamic Gameplay:** Procedurally generated environments and challenges ensure every playthrough is unique.  
- **Cultural Representation:** Environments, items, and lore steeped in HBCU traditions.  
- **Adaptive AI:** Intelligent enemies and bosses that respond to player actions.  
- **Replayability:** Endless combinations of items, levels, and events for high replay value.  
- **Customizable Companion:** Upgrade and specialize your Bison companion in combat or support roles.  

---

## **Getting Started**  

### **Prerequisites**  
- [Godot Engine](https://godotengine.org/) (Version 3.5 or later)  
- Python 3.x (Optional, for additional tools/scripts)  
- Git for version control  

### **Installation**  
1. **Clone the Repository:**  
   ```bash
   git clone https://github.com/your-username/rogue-bison.git
   cd rogue-bison
   ```

2. **Open in Godot:**  
   - Launch Godot and load the project by selecting the cloned directory.  

3. **Run the Game:**  
   - In Godot, press the **Play** button to start the game.  

4. **Optional: Install Dependencies:**  
   If using any Python-based tools or scripts, install dependencies with:  
   ```bash
   pip install -r requirements.txt
   ```

---

## **Technologies Used**  
- **Game Engine:** [Godot](https://godotengine.org/)  
- **Language:** GDScript (Python-like scripting for Godot)  
- **Database:** SQLite/Firebase for persistent game data  
- **Collaboration Tools:**  
  - [Figma](https://figma.com/) for UI/UX design  
  - [GitHub](https://github.com/) for version control  
  - Jira for project management  

---

## **Game Design Overview**  
### **Core Gameplay:**  
- Top-down 2D combat reminiscent of *The Binding of Isaac*.  
- Procedural generation for dynamic levels and endless replayability.  
- AI-driven bosses with multiple phases and evolving tactics.  

### **Narrative:**  
- Players navigate a branching storyline filled with Howard University pride and rival mascot lore.  
- Decisions impact NPC relationships, gameplay, and story outcomes.  

### **Art Style:**  
- Vibrant 2D visuals inspired by HBCU culture.  
- Simple character sprites contrasted with dramatic, larger-than-life bosses.  

---

## **Contributing**  
We welcome contributions to **Rogue Bison**!  

### **How to Contribute:**  
1. Fork the repository.  
2. Create a new branch:  
   ```bash
   git checkout -b feature/YourFeatureName
   ```  
3. Commit your changes:  
   ```bash
   git commit -m "Add some feature"
   ```  
4. Push to the branch:  
   ```bash
   git push origin feature/YourFeatureName
   ```  
5. Open a Pull Request.  

### **Contribution Guidelines:**  
- Adhere to the project’s coding style and commit message format.  
- Test your changes thoroughly before submitting a pull request.  
- Review the [Issues](#) tab for tasks and bug fixes.  

---

## **License**  
Distributed under the MIT License. See `LICENSE` for more information.

---

## **Contact**  
**Pixelated Intellects**  
- Kamryn Tate  
- Xavier Njoku  
- Yordanos Tessema  
- Jahsere Rush  
- Temi Anjorin  

**Project Repository:** [https://github.com/kamrynt/rogue-bison](https://github.com/your-username/rogue-bison)  

---

## **How to Play**
- **WASD**: move   **Arrow keys**: shoot (combine for diagonals)
- **Q** (or Ctrl+B): summon your Bison companion (Heal or Attack, 10 s cooldown)
- **E** (or Enter): go through a door or pick up an item   **Esc**: pause

Hampton crashes Bison 101 orientation and steals the MEAC trophy. Peri sets out to win it back across seven stages, each one a part of campus with its own rival boss (order set by the team's design doc and Kam):

| Stage | Zone | Boss |
| --- | --- | --- |
| 1 | The Yard | The Howard Bison, who joins Peri as her companion once beaten (Q to call it) |
| 2 | Founders Library | NC Central Eagle |
| 3 | Campus Classrooms (desks block shots, so use them as cover) | Morgan State Bear |
| 4 | Burr Gymnasium | SC State Bulldog |
| 5 | Blackburn Cafeteria | Delaware State Hornet |
| 6 | Greene Stadium | Norfolk State Spartan |
| 7 | Cramton Auditorium | The Hampton Pirate and his crew |

Every boss fights in three phases, with a roar, a flash and a taunt at each phase change. Each hit on Peri costs half a heart or a full heart. Clear a room to unlock its doors (green arrows are open, red are locked). Reward rooms hold power-ups: walk up to one to see what it does, then press E. After each rival boss you choose to finish them off or spare them, and that choice decides which of three endings you get. If Peri is knocked out, **Retry stage** puts you back at the start of that stage, and the end screen shows your completion %, kills, rooms cleared and deaths.

**Coins, the C-store and leveling.** Enemies and cleared rooms drop coins. From stage 2 on, every stage starts at the C-store, which sells three random items (Homecoming Jacket, Mecca Hoodie, Yardfest Speaker, Library Coffee, Bison Lanyard, Bison Pride, Grandma's Plate) and runs the Bison upgrade station. There you train the Bison once as a **fighter** (harder hits, and Q sends it straight in) or a **healer** (it shows up on its own when you're low, and from level 2 it adds a shield), then level it up to 3. Kills earn XP, and every level-up lets you put a point into Quick Hands (fire rate), Big Heart (+1 heart) or Bison Bond (Bison cooldown and damage). Items stack, and the pause menu shows your build.

Testing shortcut for the web build: `index.html?stage=4&boss=1` starts on stage 4 with the boss in the first room.

---

## **Web Build (itch.io / browser)**
The project uses the **Compatibility** renderer so it runs on WebGL 2 in the browser.

1. Install Godot **4.3** and its export templates (Editor → Manage Export Templates).
2. Project → Export → pick the **Web** preset → Export Project (writes to `build/web/`).
   Or from a terminal: `godot --headless --export-release Web build/web/index.html`
3. Zip the *contents* of `build/web/` (so `index.html` is at the top of the zip) and upload it to itch.io as an HTML game.

Thread support is off in the preset, so the build works on itch.io without special server headers.
Note: the web build's file system is case-sensitive, so `res://` paths must match folder names exactly (`Scenes/`, not `scenes/`).
