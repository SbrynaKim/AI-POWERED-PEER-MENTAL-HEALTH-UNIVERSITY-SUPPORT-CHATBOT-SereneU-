import base64
import requests
import os

mermaid_code = """
gantt
    title SereneU: Complete FYP Project Timeline (Aug 2025 - Apr 2026)
    dateFormat  YYYY-MM-DD
    axisFormat %d/%m

    section FYP Part 1: Initiation & Analysis
    Project Intro & Scope             :p1_1, 2025-08-05, 7d
    Problem & Objectives              :p1_2, 2025-08-12, 7d
    Literature Review (Initial)       :p1_3, 2025-08-19, 7d
    Literature Review (Deep)          :p1_4, 2025-08-26, 7d
    Research Gap & Significance       :p1_5, 2025-09-02, 7d
    Methodology Planning              :p1_6, 2025-09-09, 14d
    Data Collection Methods           :p1_7, 2025-09-23, 7d
    System Design & Flowcharts        :p1_8, 2025-09-30, 7d
    System Requirements               :p1_9, 2025-10-07, 7d

    section FYP Part 1: Exploration
    Survey/Interview Instrument       :p1_10, 2025-10-14, 7d
    Instrument Validation             :p1_11, 2025-10-21, 7d
    Initial Data Collection           :p1_12, 2025-10-28, 7d
    Data Analysis Plans               :p1_13, 2025-11-04, 6d
    Final FYP1 Presentation           :crit, p1_14, 2025-11-10, 1d

    section FYP Part 2: Implementation
    Brainstorming & Title Selection    :p2_1, 2025-12-23, 7d
    UI/UX Design (Login, Profile)      :p2_2, 2025-12-30, 7d
    System Flow & Activity Diagrams    :p2_3, 2026-01-06, 8d
    Implementation: Login & Registration:p2_4, 2026-01-14, 7d
    Chatbot Module Development          :p2_5, 2026-01-21, 6d
    (Mid-Term Break)                    :milestone, 2026-01-22, 5d
    Database Connectivity & Integration :p2_6, 2026-01-27, 7d

    section FYP Part 2: Testing & Final
    Unit Testing Chatbot/Login          :p2_7, 2026-02-03, 8d
    Debugging & Interface Improvements  :p2_8, 2026-02-11, 7d
    Integration Testing                 :p2_9, 2026-02-18, 6d
    UI Finalization & Optimization      :p2_10, 2026-02-24, 7d
    System Documentation                :p2_11, 2026-03-03, 7d
    Final Report Writing                :p2_12, 2026-03-10, 8d
    Final Presentation Prep             :p2_13, 2026-03-18, 15d
    Final FYP2 Submission               :crit, p2_14, 2026-04-02, 1d
"""

# Encode the mermaid code
encoded = base64.b64encode(mermaid_code.strip().encode('utf-8')).decode('utf-8')
url = f"https://mermaid.ink/img/{encoded}"

print(f"Downloading from: {url}")
response = requests.get(url)
if response.status_code == 200:
    output_path = r"C:\Users\aa\.gemini\antigravity\brain\6146dfb7-4c66-4315-8457-583af19dd884\artifacts\complete_gantt_chart.png"
    with open(output_path, "wb") as f:
        f.write(response.content)
    print(f"Success: Image saved to {output_path}")
else:
    print(f"Error: {response.status_code}")
    print(response.text)
