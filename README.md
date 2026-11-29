# VectisAI – Automated Job Hunt for Working Students & Interns

An n8n workflow that searches LinkedIn, Bundesagentur für Arbeit, and WorkingStudentJobs.de every morning, deduplicates results, scores each job against your CV using the Gemini API, and emails you a daily digest **plus** a tailored CV and cover letter (Anschreiben) in PDF form for every job above your match threshold.

---

## Table of Contents

1. [How it works](#how-it-works)
2. [Prerequisites](#prerequisites)
3. [Step 1 – Start Docker](#step-1--start-docker)
4. [Step 2 – Create your Gemini API key](#step-2--create-your-gemini-api-key)
5. [Step 3 – Set up an email credential (SMTP)](#step-3--set-up-an-email-credential-smtp)
6. [Step 4 – Import the workflows into n8n](#step-4--import-the-workflows-into-n8n)
7. [Step 5 – Fill in the Config node](#step-5--fill-in-the-config-node)
8. [Step 6 – Build your PROFILE with an LLM](#step-6--build-your-profile-with-an-llm)
9. [Tuning & tips](#tuning--tips)
10. [File overview](#file-overview)

---

## How it works

```
Every morning at 07:30
       │
       ▼
  Config node ──► generates every search query combination
       │
       ├──► LinkedIn (public guest API)
       ├──► Bundesagentur für Arbeit (official REST API)
       ├──► WorkingStudentJobs.de
       └──► (more sources in the Review workflow)
       │
       ▼
  Merge + deduplicate + filter already-seen jobs
       │
       ├──► Daily digest e-mail  (all new jobs, plain text)
       │
       └──► For each job above minScore:
                │
                ▼
           Gemini API ──► tailored CV + Anschreiben (JSON)
                │
                ▼
           Typst renderer ──► PDF
                │
                ▼
           E-mail with PDF attachment
```

There are **two workflow files**:

| File | Purpose |
|---|---|
| `VectisAI.json` | Main daily automation – runs every morning |
| `VectisAI - Review.json` | Manual trigger – paste any job link, get a CV + letter in ~1 min |

---

## Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) installed and running
- A Google account (for Gemini API)
- A Gmail account **or** any SMTP mail provider

---

## Step 1 – Start Docker

```bash
# In this folder:
docker compose up -d
```

Then open **http://localhost:5678** in your browser. n8n will ask you to create a free local account (no payment needed).

> [!NOTE] The `files/` folder on your PC maps directly into the container. `seen.json` and `backlog.json` are written here automatically — do not delete them while the workflow is running.

---

## Step 2 – Create your Gemini API key

The workflow calls the Gemini API to score each job and generate your tailored CV.

1. Go to **https://aistudio.google.com/apikey**
2. Click **Create API key** → choose an existing Google Cloud project (or create one)
3. Copy the key — you only see it once

**Add it to n8n:**

1. In n8n, go to **Settings → Credentials → New Credential**
2. Search for **"Header Auth"**
3. Fill in:
   - **Name:** `Gemini API key (header: x-goog-api-key)`
   - **Name (header field):** `x-goog-api-key`
   - **Value:** *(paste your API key)*
4. Save

> [!TIP] The free Gemini tier (1 500 requests/day) is enough for daily use. The workflow batches requests at 15-second intervals to stay within rate limits.

---

## Step 3 – Set up an email credential (SMTP)

The workflow sends you two e-mails each morning: a job digest and (separately) the PDFs. You need an SMTP credential.

### Option A – Gmail (recommended)

Gmail requires an **App Password** — your normal Gmail password will not work.

1. Go to your Google Account → **Security**
2. Enable **2-Step Verification** (required for App Passwords)
3. Go to **Security → App passwords**
4. Select app: **Mail** / device: **Other** → name it `n8n` → click **Generate**
5. Copy the 16-character password

**Add it to n8n:**

1. In n8n, go to **Settings → Credentials → New Credential**
2. Search for **"SMTP"**
3. Fill in:
   - **Name:** `SMTP account`
   - **Host:** `smtp.gmail.com`
   - **Port:** `465`
   - **SSL/TLS:** ✅ enabled
   - **User:** `your.address@gmail.com`
   - **Password:** *(the 16-character App Password, not your Gmail password)*
4. Save and **Test** — you should see a green success message

### Option B – Other providers

| Provider | Host | Port | SSL |
|---|---|---|---|
| Outlook / Hotmail | `smtp-mail.outlook.com` | `587` | STARTTLS |
| Yahoo Mail | `smtp.mail.yahoo.com` | `465` | SSL |
| Brevo (free 300/day) | `smtp-relay.brevo.com` | `587` | STARTTLS |
| Mailgun | `smtp.mailgun.org` | `587` | STARTTLS |

> [!IMPORTANT] The credential **name in n8n must be exactly** `SMTP account` — that is what the workflow nodes reference. If you name it differently, open each email node and re-select the credential.

---

## Step 4 – Import the workflows into n8n

1. In n8n, click **+ New workflow** → **Import from file**
2. Import `VectisAI.json`
3. Repeat for `VectisAI - Review.json`
4. Open each workflow and check that the credentials on the red/orange nodes are correctly linked (Gemini + SMTP)
5. Toggle the workflow **Active** (top-right switch)

---

## Step 5 – Fill in the Config node

Open `VectisAI.json` → click the **Config** node → edit the code at the top of the `// ===== EDIT HERE =====` section.

### Contact block (your personal info)

```js
contact: {
  name:         "Jane Doe",
  street:       "Musterstraße 12",
  city:         "80331 München",
  email:        "jane@example.com",      // shown on the CV header
  phone:        "+49 1234 567890",
  links:        "github.com/jane-doe",   // LinkedIn, GitHub, portfolio — one line
  availability: "15 Std./Woche, ab 01.03.2027",  // leave "" if flexible
  birthdate:    "",                      // optional, leave "" to omit
  nationality:  ""                       // optional, leave "" to omit
},
```

### Search terms

```js
// German job boards search: "Werkstudent <term>" and "Praktikum <term>"
const deFields = ["Data Science", "Automatisierung", "Embedded", "Mechatronik"];

// English job boards search: "Working Student <term>" and "Internship <term>"
const enFields = ["Data Science", "Automation", "Embedded", "Robotics"];

// Specific companies to follow (searched with all 4 title variants)
const companies = ["Siemens", "Infineon", "BMW"];
```

> [!TIP] Keep each list to 8–12 terms. More terms = more API calls and slower runs. The workflow already deduplicates jobs that appear in multiple searches.

### Location & radius

```js
location:          "München",   // city for Werkstudent search
radius:            25,          // km radius around that city
internshipLocation:"Bayern",    // broader area for Praktikum
internshipRadius:  200,
```

### Thresholds

```js
minScore: 60,   // 0-100 — only jobs at or above this get a CV generated
                // raise to 70-75 to cut down on e-mails
maxNew:   8,    // max PDFs generated per day (English-speaking jobs come first)
hours:    48,   // how far back to look (48h gives overlap to avoid missing jobs)
```

### Exclude list

```js
exclude: ["Senior", "Bachelorarbeit", "Masterarbeit", "Abschlussarbeit"]
// Titles containing any of these words are silently dropped
```

---

## Step 6 – Build your PROFILE with an LLM

The **PROFILE** block inside the **"Build Gemini request"** node is what Gemini uses to write your CV. It must contain **only facts you are comfortable claiming** — the system prompt explicitly forbids the model from inventing anything.

### Paste this prompt into any LLM (ChatGPT, Gemini, Claude…)

---

```
I need you to convert my CV into a structured PROFILE block for a job-hunt AI workflow.

Rules:
- Use ONLY information I give you. Do not add anything I did not mention.
- Be factual and concise — this is a data source, not a narrative.
- Keep dates as written (e.g. "10/2024 – present").
- For SKILLS, group by category (Programming, AI & Data, Tools, Hardware, etc.).
- For PROJECTS, include: name, tech stack, and 3–5 specific accomplishments.
- For EXPERIENCE, include: role, employer, dates, and 3–4 bullet points of what you actually did.
- Write everything in English.

Output the result as plain text in exactly this format:

NAME: [Full name], [City]. Languages: [language] [level], [language] [level].
EDUCATION:
- [Degree], [University], [Start] – [End]. Coursework: [relevant subjects].
EXPERIENCE:
- [Employer], [City]. [Role], [Start] – [End]. [Bullet 1]. [Bullet 2]. [Bullet 3].
PROJECTS:
1. [Project Name] ([tech stack]): [what it does, specific results, tools used].
2. ...
ENGAGEMENT:
- [Organisation], [Role], [Start] – [End]: [1-2 lines of what you did].
SKILLS:
- Programming: [comma list]
- AI & Data: [comma list]
- Automation & Web: [comma list]
- Dev/Tools: [comma list]
- Hardware: [comma list]

Here is my CV:

[PASTE YOUR CV TEXT HERE]
```

---

Once the LLM gives you the PROFILE block, **paste it** into the `VectisAI.json` workflow:

1. Open the **"Build Gemini request"** node
2. Find the line starting with `const PROFILE = \``
3. Replace everything between the backticks with your new PROFILE
4. Save

> [!IMPORTANT] The PROFILE is the **only source of truth** for the AI. If a skill or experience is not in the PROFILE, the model will not claim it — that is by design.

---

### Prompt for the Config job fields

If you are unsure which search terms to use, ask an LLM:

```
I am looking for Werkstudent and Praktikum jobs in [your field, e.g. "engineering physics and data science"].

Based on my background below, suggest:
1. 8–10 German search field keywords (single words or short phrases used on German job boards, e.g. "Automatisierung", "Embedded", "Mechatronik")
2. 8–10 English equivalents (e.g. "Automation", "Embedded", "Robotics")
3. 5 companies in [city] in my field worth following

My background:
[paste the PROFILE block you just created, or a short summary of your skills and interests]
```

Paste the results straight into the `deFields`, `enFields`, and `companies` arrays in the Config node.

---

## Tuning & tips

| Goal | What to change |
|---|---|
| Too many irrelevant jobs | Raise `minScore` to 70–75 or add titles to `exclude` |
| Missing jobs | Lower `minScore` or add more keywords to `deFields` / `enFields` |
| Test without sending real e-mails | Set `ignoreSeen: true` in Config — workflow runs but doesn't save state |
| Run on demand instead of daily | Disable the Schedule trigger and use the manual **Execute Workflow** button |
| Change the run time | Edit the cron expression in the **"Every morning"** Schedule node (`30 7 * * *` = 07:30 daily) |

---

## File overview

```
VectisAI - Auto/
├── docker-compose.yml          # Spins up n8n + Gotenberg (PDF renderer)
├── Dockerfile                  # Adds the Typst CLI into the n8n image
├── VectisAI.json               # Main daily workflow (import into n8n)
├── VectisAI - Review.json      # Manual single-job workflow (import into n8n)
├── .gitignore                  # Excludes runtime data files from git
├── README.md                   # This file
└── files/                      # Runtime data (git-ignored, auto-created)
    ├── seen.json               # All job IDs seen so far (rolling 90-day window)
    ├── backlog.json            # Werkstudent jobs not yet processed
    └── internship.json         # Praktikum jobs not yet processed
```
