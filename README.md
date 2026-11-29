# VectisAI – Automated Job Hunt for Working Students & Interns

An n8n workflow that searches LinkedIn, Bundesagentur für Arbeit, WorkingStudentJobs.de, and Adzuna every morning, removes duplicates, scores each job against your CV using the Gemini API, and e-mails you a daily digest **plus** a tailored CV and Anschreiben (cover letter) PDF for every job above your match threshold.

**Two workflows:**
| File | What it does |
|---|---|
| `VectisAI - Automatic Job Finder and Applicator.json` | Runs every morning — searches all sources, scores, generates PDFs |
| `VectisAI - Reviewer.json` | Manual trigger — paste any job link or a backlog job, get a CV + letter in ~1 min |

---

## Setup overview

```
1. Install Docker        → the program that runs n8n on your PC
2. Get the project files → clone or download this repository
3. Start n8n             → n8n runs at http://localhost:5678
4. Gemini API key        → AI that writes and scores your CV
5. Email (SMTP) key      → sends you the results
6. Import workflows      → load both JSON files into n8n
7. Edit Config node      → your name, location, what jobs to search
8. Edit PROFILE block    → your CV in the format the AI expects
```

> [!NOTE] n8n runs on **your own computer**. The daily schedule only fires while your PC is on and Docker is running. If the PC is off at 07:30, the run is skipped.

---

## 1. Install Docker

Docker is a free program that runs n8n in an isolated container, so you don't have to install n8n, Node.js, or anything else yourself. You only need to do this once.

### Windows

1. Download **Docker Desktop** from **https://www.docker.com/products/docker-desktop/** and choose *Download for Windows* (AMD64 for most PCs, ARM64 for Snapdragon laptops)
2. Run the installer. Leave **Use WSL 2 instead of Hyper-V** ticked
3. Restart your PC if the installer asks
4. Start **Docker Desktop** from the Start menu and accept the terms (signing in is optional and not needed)
5. Wait until the whale icon in the taskbar stops animating and Docker Desktop says **Engine running**

### macOS

1. Download **Docker Desktop** from **https://www.docker.com/products/docker-desktop/**. Choose *Apple Silicon* for M1/M2/M3/M4 Macs, or *Intel chip* for older Macs (Apple menu → About This Mac shows which you have)
2. Open the `.dmg` and drag Docker into **Applications**
3. Start Docker from Applications and accept the terms
4. Wait until the whale icon in the menu bar says Docker is running

### Linux

Install Docker Engine plus the Compose plugin by following the official guide for your distribution: **https://docs.docker.com/engine/install/**. On Ubuntu/Debian the quick way is:

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER   # then log out and back in
```

### Check that it works

Open a terminal (Windows: **PowerShell**) and run:

```bash
docker --version
docker compose version
```

Both should print a version number. If you get "command not found", Docker isn't installed correctly or Docker Desktop isn't running yet.

> [!TIP] In Docker Desktop → **Settings → General**, tick **Start Docker Desktop when you sign in to your computer**. That way n8n is ready every morning without you opening anything.

---

## 2. Get the project files

You need this repository's files on your PC (`docker-compose.yml`, the two workflow JSON files, and so on).

**Option A: with Git** (recommended, installed from https://git-scm.com/downloads if you don't have it):

```bash
git clone https://github.com/Aeryx-Git/VectisAI.git
cd VectisAI
```

**Option B: without Git:** on the GitHub page click **Code → Download ZIP**, unzip it, and open a terminal inside the unzipped folder.

---

## 3. Start n8n

Make sure Docker Desktop is running, then run this inside the project folder (the one containing `docker-compose.yml`):

```bash
docker compose up -d
```

The first start downloads n8n and can take a few minutes. When it finishes, open **http://localhost:5678** and create a free local n8n account (no payment required). This account exists only on your PC.

Useful commands:

```bash
docker compose ps        # is it running?
docker compose logs -f   # see what n8n is doing (Ctrl+C to leave)
docker compose down      # stop n8n
```

> [!NOTE] The `files/` folder on your PC maps into the container. `seen.json` and `backlog.json` are written here automatically. Do not delete them while the workflow is running.

---

## 4. Create a Gemini API key

The workflow calls Gemini to score jobs and write your tailored CV.

1. Go to → **https://aistudio.google.com/apikey**
2. Click **Create API key** and copy it (you only see it once)

**Add it to n8n:**

1. In n8n: **Settings → Credentials → + Add credential**
2. Search for **Header Auth**
3. Fill in:
   ```
   Name (credential name) : Gemini API key (header: x-goog-api-key)
   Name  (the header)     : x-goog-api-key
   Value                  : YOUR_API_KEY_HERE
   ```
4. **Save**

> [!TIP] The free Gemini tier (1 500 requests/day) is enough. The workflow spaces requests 15 seconds apart to stay within limits.

---

## 5. Create an email (SMTP) key

The workflow sends you two emails each morning: a job list and (separately) the PDFs.

### Gmail — step by step

Gmail blocks normal passwords for apps. You need an **App Password**.

1. Go to your Google Account → **Security**
2. Turn on **2-Step Verification** (required)
3. Go to **Security → App passwords**
4. App: **Mail** · Device: **Other** → name it `n8n` → **Generate**
5. Copy the 16-character password shown (spaces don't matter)

**Add it to n8n:**

1. In n8n: **Settings → Credentials → + Add credential**
2. Search for **SMTP**
3. Fill in:
   ```
   Credential name : SMTP account
   Host            : smtp.gmail.com
   Port            : 465
   SSL/TLS         : ON
   User            : your.address@gmail.com
   Password        : (the 16-character App Password)
   ```
4. Click **Test** — you should see a green tick
5. **Save**

> [!IMPORTANT] The credential name in n8n **must be exactly** `SMTP account` — that is what every email node in the workflow looks for.

### Other email providers

| Provider | Host | Port | Security |
|---|---|---|---|
| Outlook / Hotmail | `smtp-mail.outlook.com` | `587` | STARTTLS |
| Yahoo Mail | `smtp.mail.yahoo.com` | `465` | SSL |
| Brevo (free 300/day) | `smtp-relay.brevo.com` | `587` | STARTTLS |

---

## 6. Import the workflows

1. In n8n, create a new workflow (**+** button), then click the **⋯** menu in the top-right → **Import from file**
2. Import `VectisAI - Automatic Job Finder and Applicator.json`
3. Repeat for `VectisAI - Reviewer.json`
4. Open each workflow — any node with a red border needs you to pick the matching credential
5. Toggle the main workflow **Active** (switch in the top-right corner)

---

## 7. Edit the Config node

The **Config** node is the first place you edit. It controls your contact details, what jobs to search for, and where.

**How to open it:** open `VectisAI - Automatic Job Finder and Applicator` in n8n, double-click the node named **Config**, and edit the code in the window that opens. Close the window and press **Save** (Ctrl+S) when done.

You will see a block at the top marked `// ===== EDIT HERE =====`. Everything below that line and before `// ====================` is yours to change.

### What the editable section looks like

```js
// ===== EDIT HERE =====
// German search terms  → "Werkstudent <term>" and "Praktikum <term>"
const deFields = ["Data Science", "KI", "Automatisierung", "Embedded", "Mechatronik"];   // replace with your own

// English search terms → "Working Student <term>" and "Internship <term>"
const enFields = ["Data Science", "AI", "Automation", "Embedded", "Robotics"];           // replace with your own

// Companies to follow (searched with all 4 title variants)
const companies = ["Infineon", "BMW"];                                                   // replace with your own

const cfg = {
  location:          "München",  radius: 25,          // Werkstudent city + km radius
  internshipLocation:"Bayern",   internshipRadius: 200,// Praktikum area
  hours: 48,         // how far back to look (overlap is fine, duplicates removed)
  mentionGap: true,  // AI may add ONE honest sentence about a missing requirement

  contact: {
    name:         "YOUR_FULL_NAME",
    street:       "YOUR_STREET",
    city:         "YOUR_CITY_POSTCODE",   // e.g. "12345 München"
    email:        "YOUR_EMAIL",           // shown on the CV header
    phone:        "YOUR_PHONE",
    links:        "YOUR_GITHUB",          // GitHub / LinkedIn / portfolio
    availability: "",                     // optional, e.g. "15 Std./Woche, ab 01.03.2027"
    birthdate:    "",                     // optional — leave "" to omit
    nationality:  ""                      // optional — leave "" to omit
  },

  minScore: 60,      // 0–100 — only jobs at or above this score get a PDF
  maxNew:   8,       // max PDFs generated per day (English jobs come first)
  ignoreSeen: false, // true = test mode: show all jobs again without saving state

  exclude: ["Senior", "Bachelorarbeit", "Masterarbeit", "Abschlussarbeit"]
};
// ====================
```

### Use an LLM to fill in your search terms

Paste this prompt into ChatGPT, Gemini, or Claude:

---

> I am setting up a job-search automation for Werkstudent and Praktikum positions in Germany.
>
> Based on my background below, give me:
> 1. **8–10 German keywords** for `deFields` — single words or short phrases used on German job boards (e.g. `"Automatisierung"`, `"Embedded"`, `"Mechatronik"`)
> 2. **8–10 English keywords** for `enFields` — the English equivalents (e.g. `"Automation"`, `"Embedded"`, `"Robotics"`)
> 3. **3–5 specific companies** in `[your city]` worth following in my field
>
> Output them as three JavaScript arrays I can paste directly into the code, like this:
> ```js
> const deFields = ["...", "..."];
> const enFields = ["...", "..."];
> const companies = ["...", "..."];
> ```
>
> My background:
> [paste a short summary of your degree, skills, and interests]

---

Paste the three arrays directly into the Config node, replacing the existing ones.

---

## 8. Edit the PROFILE block (your CV)

The **PROFILE** is inside the **"Build Gemini request"** node. It is the **only source of truth** the AI uses to write your CV and cover letter — if something is not in PROFILE, the model will not claim it.

**How to open it:** in the same workflow, double-click the node named **Build Gemini request** and edit the code. Press **Save** (Ctrl+S) when done.

Look for the section starting with:
```js
// ===== EDIT: your master profile. Gemini may ONLY use what is written here. =====
const PROFILE = `
```

Replace everything between the backticks `` ` `` with the output of the LLM prompt below.

### The required PROFILE format

The PROFILE must follow this exact template:

```
NAME: Full Name, City. Languages: English C1, German B2, [other] native.
EDUCATION:
- Degree, University, MM/YYYY – MM/YYYY. Coursework: subject1, subject2, subject3.
- Degree, University, MM/YYYY – MM/YYYY. Coursework: (leave blank or omit if not relevant).
EXPERIENCE:
- Employer, City. Role, MM/YYYY – MM/YYYY. What you did (1 sentence). What you achieved (1 sentence). What you used (1 sentence).
PROJECTS:
1. Project Name (Origin) (tech stack, comma separated): what it does; specific result or metric; tool used for X; tool used for Y.
2. Project Name (Origin) (tech stack): ...
ENGAGEMENT:
- Organisation, City. Role, MM/YYYY – MM/YYYY: what you did in 1–2 sentences.
SKILLS:
- Programming: Python, JavaScript, C++, SQL, ...
- AI & Data: scikit-learn, PyTorch, pandas, ...
- Automation & Web: n8n, Playwright, Streamlit, ...
- Dev/Tools: Git, Docker, Jupyter, LaTeX, ...
- Hardware: Oscilloscope, Multimeter, Breadboard, ...
```

**Rules the AI enforces:**
- It will **only** use facts from PROFILE — no invented skills, tools, or numbers
- Skills not listed here will never appear on a generated CV
- Project "Origin" options: `Personal project`, `University project`, `Kaggle course (final project)`, `Internship project`

### LLM prompt to convert your CV into PROFILE format

Paste this prompt into ChatGPT, Gemini, or Claude:

---

> I need to convert my CV into a structured PROFILE block for a job-hunt AI tool. The tool's AI will read this block and use it — and **only** this — to write tailored CVs and cover letters. So every fact must be accurate, and nothing should be added that is not in my CV.
>
> **Rules:**
> - Use ONLY information I give you. Add nothing I did not mention.
> - Be specific and factual — this is a data source, not a narrative essay.
> - Keep dates in `MM/YYYY` format (e.g. `10/2024`). Use `present` if still ongoing.
> - For PROJECTS, list the origin in brackets first (Personal project / University project / Kaggle course / Internship project), then the tech stack in a second bracket, then 4–6 specific bullet points separated by semicolons.
> - For EXPERIENCE, write 3–4 short factual sentences: what you did, what you achieved, what tools you used.
> - For SKILLS, group into these categories exactly: `Programming`, `AI & Data`, `Automation & Web`, `Dev/Tools`, `Hardware`. Only include skills I actually used.
> - Write everything in English.
>
> **Output the result as plain text using exactly this template** (replace the placeholders):
>
> ```
> NAME: [Full name], [City]. Languages: [language] [level], [language] [level].
> EDUCATION:
> - [Degree], [University], [MM/YYYY] – [MM/YYYY or present]. Coursework: [subject1], [subject2], [subject3].
> EXPERIENCE:
> - [Employer], [City]. [Role], [MM/YYYY] – [MM/YYYY or present]. [What you did sentence.] [What you achieved sentence.] [Tools used sentence.]
> PROJECTS:
> 1. [Project Name] ([Origin]) ([tech stack]): [fact]; [fact]; [fact]; [fact].
> 2. [Project Name] ([Origin]) ([tech stack]): [fact]; [fact]; [fact]; [fact].
> ENGAGEMENT:
> - [Organisation], [City]. [Role], [MM/YYYY] – [MM/YYYY or present]: [1–2 sentences of what you did].
> SKILLS:
> - Programming: [comma list]
> - AI & Data: [comma list]
> - Automation & Web: [comma list]
> - Dev/Tools: [comma list]
> - Hardware: [comma list]
> ```
>
> Here is my CV:
>
> [PASTE YOUR FULL CV TEXT HERE]

---

Once the LLM gives you the output, paste it between the backticks in the **"Build Gemini request"** node, replacing the existing PROFILE text.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `docker: command not found` | Docker isn't installed, or the terminal was opened before installing. Close and reopen it |
| `Cannot connect to the Docker daemon` / `error during connect` | Docker Desktop isn't running. Start it and wait for **Engine running** |
| `http://localhost:5678` doesn't load | Run `docker compose ps`. If n8n isn't listed, run `docker compose up -d` again and check `docker compose logs` |
| Port 5678 already in use | Another program uses it. Stop that program, or change the left number in `5678:5678` in `docker-compose.yml` |
| Windows: WSL 2 error | Run `wsl --install` in an admin PowerShell, restart, then start Docker Desktop |
| Workflow node has a red border | Open it and select the matching credential (Gemini key or `SMTP account`) |
| No email arrived | Check the spam folder, then re-test the SMTP credential. Gmail needs an App Password |

---

## Quick-reference: tuning the workflow

| Goal | What to change |
|---|---|
| Too many irrelevant PDFs | Raise `minScore` to 70–75 |
| Missing jobs you expected | Add more terms to `deFields` / `enFields`, or lower `minScore` |
| Test without sending real emails | Set `ignoreSeen: true` |
| Run at a different time | Edit the cron in the **Schedule trigger** node (`30 7 * * *` = 07:30 daily) |
| Change max PDFs per day | Raise or lower `maxNew` |
| Stop titles like "Senior" | Add them to the `exclude` list |

