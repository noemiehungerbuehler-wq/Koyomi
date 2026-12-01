# Koyomi

A minimal, cycle-aware iOS pill-tracking application built with **SwiftUI** and **SwiftData**.

> **Disclaimer:** This application was created specifically for the **Mizzy Gynial** birth control pill and follows its specific medical instructions and protocol rules for missed pills. It may not apply to other contraceptive pills with different formulations or schedules.
>
> **Note:** This application was developed with the assistance of AI.

---

## Why Koyomi?

Taking a daily birth control pill comes with two recurring pain points:
1. **Tracking consistency:** Manually keeping an agenda of daily intake is tedious and easy to neglect.
2. **Uncertainty after a missed pill:** When a pill is forgotten, figuring out the right course of action is stressful and confusing because the required steps depend on **which week of the pack** the pill was missed in, whether **two consecutive pills** were missed, and whether **sexual intercourse** occurred recently.

**Koyomi** eliminates this friction by turning daily pill tracking into a **one-click routine** and automatically determining the exact **Mizzy Gynial** protocol and schedule adjustments whenever a pill is missed.

---

## Getting Started

1. Open `Koyomi.xcodeproj` in **Xcode**.
2. Select an iOS Simulator or a connected iPhone as the run destination.
3. Press **Cmd + R** (`⌘R`) to build and run the app.
4. Open the **Profil** tab to set your pack start date, regimen (`Avec pause` or `En continu`), reminder time, and enable notifications.

---

## Features

### 1. One-Click Daily Home Screen (`HomeView`)
* **Dynamic Cycle State Machine:** Automatically adapts to the current time and cycle phase:
  * **Upcoming:** Displays a live, nearest-hour countdown until the next scheduled pill (`Prends ton médicament anti-bébé dans X h`) with a single **"Je l’ai pris"** button.
  * **Overdue (< 12h):** Alerts the user how many hours late they are while confirming it is still safe to take the pill immediately.
  * **Missed (> 12h):** Prompts the user to confirm whether they took the pill before the 12-hour window expired (`Oui, je l’ai pris` / `Non, j’ai oublié`).
  * **On Break:** Shows the remaining days of the 7-day break (`Reprends dans X j`) and lets the user skip the pause on day 1 with a single tap (**"Je la prends en continu"**).
 
Screenshots showing each possible state of the Home Screen
<p align="center">
  <img width="200" alt="menu_on_time" src="https://github.com/user-attachments/assets/f36b913e-7b97-4956-b1cc-a6db520013be" />
  <img width="200" alt="menu_late" src="https://github.com/user-attachments/assets/63c3ecce-edc7-4047-98b0-40341d63fb04" />
  <img width="200" alt="menu_forgotten_less12h" src="https://github.com/user-attachments/assets/4f4795ed-2090-4e5e-8472-17f2a6b1bded" />
  <img width="200" alt="menu_break" src="https://github.com/user-attachments/assets/fa3a3a35-ebce-4c9a-98d1-c73c685d560a" />



### 2. Automated Forgotten-Pill Guidance (`ForgottenPillDisclaimerView`)
When a pill is marked as forgotten, Koyomi automatically evaluates the cycle context based on **Mizzy Gynial**'s guidelines and presents tailored instructions without requiring the user to calculate pack days:
* **2 Consecutive Missed Pills:** Advises immediate consultation with a sexual health center, doctor, or hospital emergency service.
* **Week 1 (Days 1–7):** Asks whether sexual intercourse occurred in the past 7 days and provides the appropriate instructions regarding emergency contraception, taking the missed pill, and using barrier protection for the next 7 days.
* **Week 2 (Days 8–14):** Reassures the user and instructs them to take the missed pill right away (even if two pills are taken at once).
* **Week 3 (Days 15–21):** Instructs the user to take the missed pill and start a new pack without taking a break, **automatically canceling the upcoming 7-day pause** in the app's calendar and notification schedule.

Screenshots showing week 1 and 3 guidelines for missed pills
<p align="center">
  <img width="200" alt="forgotten_1st_week" src="https://github.com/user-attachments/assets/c5284892-2b39-42e3-aaf4-642e9118166a" />
  <img width="200" alt="forgotten_1st_week_sex" src="https://github.com/user-attachments/assets/a234c2c3-d4f8-4083-a40f-462c4973baa1" />
  <img width="200" alt="forgotten_3rd_week" src="https://github.com/user-attachments/assets/c7fd426e-502c-4252-bcf2-4769557fdb98" />
</p>

### 3. Multi-Month Cycle Calendar (`CalendarView`)
* **Two Display Modes:** Switch between a detailed single-column **Month** view (`Mois`) and a compact two-column **Overview** (`Vue d’ensemble`).
* **Color-Coded Cycle Tracking:** Clearly distinguishes **Taken** (green), **Forgotten** (red), **Scheduled Active Pills** (dashed white ring), **Break Week** (amber), and **Today** (solid white ring).
* **Manual Correction:** Tap any past or current day to cycle its status (`Unlogged → Taken → Forgotten → Unlogged`).

Screenshots showing the monthly calendar and the updated calendar when a pill is missed on the 3rd week
<p align="center">
  <img width="200" alt="calendar" src="https://github.com/user-attachments/assets/f514846b-8850-49fb-90bf-6b55d7e8dc94" />
  <img width="200" alt="forgotten_calendar" src="https://github.com/user-attachments/assets/b3bca969-cc6c-4c6d-8e63-eb8a59d911e6" />
</p>

### 4. Cycle-Aware Smart Notifications (`NotificationManager`)
* Dynamically schedules 30 days of local notifications at the user's chosen reminder time.
* Sends context-aware messages depending on the cycle phase:
  * **Active Pill Days:** *"Coucou, t’as pris ton médicament anti-bébé?"*
  * **Break Week:** *"Repose-toi et mange du chocolat!"*
* Automatically reschedules alerts whenever the user updates their regimen, start date, reminder time, or skips a break.

### 5. Regimen & Profile Settings (`ProfileView`)
* Supports both **With Break (21/7)** (`Avec pause`) and **Continuous** (`En continu`) regimens.
* Configure the start date of the current pack, daily reminder time, and notification permissions.

Screenshots showing the profile and the disclaimer when a pill is missed on the 3rd week and the break is canceled
<p align="center">
  <img width="200" alt="profile" src="https://github.com/user-attachments/assets/c9047563-e384-4693-95fb-65bb421cb172" />
  <img width="200" alt="forgotten_profile" src="https://github.com/user-attachments/assets/a4a36530-5868-45c2-8181-9aea97148726" />
</p>

---

## Tech Stack

* **Language:** Swift (Swift 6 concurrency compatible)
* **UI Framework:** SwiftUI
* **Persistence:** SwiftData (`UserPreferences` model)
* **Notifications:** `UserNotifications` framework

---

## Project Structure

```text
Koyomi/
├── KoyomiApp.swift                   # App entry point & SwiftData container setup
├── ContentView.swift                 # Tab navigation (Home, Calendar, Profile) & foreground notification sync
├── HomeView.swift                    # Daily countdown, one-click logging, and cycle state machine
├── CalendarView.swift                # Multi-month interactive calendar & overview grid
├── ProfileView.swift                 # Regimen, pack start date, reminder time, and notification settings
├── ForgottenPillDisclaimerView.swift # Rule resolver & contextual forgotten-pill guidance overlay
├── NotificationManager.swift         # 30-day cycle-aware local notification scheduler
├── UserPreferences.swift             # SwiftData model, 21/7 & continuous cycle math, and intake history
└── Theme.swift                       # Dark green aesthetic (#173B2B) & reusable view modifiers
```

---

## Future Roadmap

* **Sexual Intercourse Log Button:** Allow users to log sexual intercourse directly in the app so that if a pill is forgotten during Week 1, Koyomi already knows whether intercourse occurred in the preceding 7 days without having to ask.
* **Educational Information View:** Add a dedicated section explaining how hormonal birth control pills work in the body to promote awareness and understanding of the cycle.


