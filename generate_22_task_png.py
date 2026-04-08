import base64
import requests
import os

mermaid_code = """
gantt
    title SereneU: Project Timeline Breakdown (W1-W24)
    dateFormat  X
    axisFormat W%Q

    section Phase 1: Planning
    Define objectives and scope      :done, p1_1, 1, 2
    Identify stakeholders and users  :done, p1_2, 1, 3
    Literature review                :done, p1_3, 2, 4
    Gather requirements              :done, p1_4, 3, 5

    section Phase 2: Analysis
    Analyse questionnaires (63 responses) :done, p2_1, 5, 7
    Conduct counselor interview      :done, p2_2, 5, 6
    Develop diagrams and flowcharts  :done, p2_3, 6, 8
    Finalize requirements            :done, p2_4, 7, 9

    section Phase 3: Design
    Design UI wireframes (12 screens):done, p3_1, 9, 11
    Create database schema           :done, p3_2, 10, 11
    Develop ERD and DFD              :done, p3_3, 10, 12
    Design architecture and security :done, p3_4, 11, 13

    section Phase 4: Development
    Set up Flutter environment       :done, p4_1, 13, 14
    Implement Firebase authentication:done, p4_2, 13, 15
    Develop mood tracking module     :done, p4_3, 14, 16
    Integrate NLP API for chatbot    :done, p4_4, 15, 18
    Implement sentiment analysis trigger :done, p4_5, 16, 18
    Develop self-care module         :done, p4_6, 17, 19
    Create counselor dashboard       :done, p4_7, 18, 21

    section Phase 5: Testing
    Unit testing                     :done, p5_1, 21, 22
    Integration testing              :done, p5_2, 21, 23
    System testing                   :done, p5_3, 22, 23
    Alpha testing (client)           :done, p5_4, 23, 24
    Beta testing (55 students)       :done, p5_5, 23, 25
    Final report and presentation    :done, p5_6, 24, 25
"""

# Encode the mermaid code
encoded = base64.b64encode(mermaid_code.strip().encode('utf-8')).decode('utf-8')
url = f"https://mermaid.ink/img/{encoded}"

print(f"Downloading from: {url}")
response = requests.get(url)
if response.status_code == 200:
    output_path = r"C:\Users\aa\.gemini\antigravity\brain\6146dfb7-4c66-4315-8457-583af19dd884\artifacts\22_Task_Gantt_Chart.png"
    with open(output_path, "wb") as f:
        f.write(response.content)
    print(f"Success: Image saved to {output_path}")
else:
    print(f"Error: {response.status_code}")
    print(response.text)
