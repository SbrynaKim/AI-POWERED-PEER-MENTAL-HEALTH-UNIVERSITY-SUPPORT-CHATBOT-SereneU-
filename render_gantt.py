import base64
import requests
import os

mermaid_code = """
gantt
    title SereneU: Logbook Progress (Aug - Nov 2025)
    dateFormat  YYYY-MM-DD
    axisFormat %d/%m

    section Phase 1: Initiation
    Project Intro & Scope             :active, p1_1, 2025-08-05, 7d
    Problem Statements & Objectives   :p1_2, 2025-08-12, 7d

    section Phase 2: Literature Review
    Initial Lit Review (W3)           :p2_1, 2025-08-19, 7d
    Deep Literature Review (W4)       :p2_2, 2025-08-26, 7d
    Research Gap & Significance (W5)  :p2_3, 2025-09-02, 7d

    section Phase 3: Methodology & Design
    Methodology Planning (W6)         :p3_1, 2025-09-09, 14d
    Data Collection Methods (W7)      :p3_2, 2025-09-23, 7d
    System Design & Flowcharts (W8)   :p3_3, 2025-09-30, 7d
    System Requirements (W9)          :p3_4, 2025-10-07, 7d

    section Phase 4: Data Collection
    Survey/Interview Instrument (W10) :p4_1, 2025-10-14, 7d
    Instrument Validation (W11)       :p4_2, 2025-10-21, 7d
    Initial Data Collection (W12)     :p4_3, 2025-10-28, 7d

    section Phase 5: Analysis & Final
    Data Analysis Plans (W13)         :p5_1, 2025-11-04, 6d
    Final Presentation & Report (W14) :crit, p5_2, 2025-11-10, 1d
"""

# Encode the mermaid code
encoded = base64.b64encode(mermaid_code.strip().encode('utf-8')).decode('utf-8')
url = f"https://mermaid.ink/img/{encoded}"

print(f"Downloading from: {url}")
response = requests.get(url)
if response.status_code == 200:
    output_path = r"C:\Users\aa\.gemini\antigravity\brain\6146dfb7-4c66-4315-8457-583af19dd884\artifacts\gantt_chart.png"
    with open(output_path, "wb") as f:
        f.write(response.content)
    print(f"Success: Image saved to {output_path}")
else:
    print(f"Error: {response.status_code}")
    print(response.text)
