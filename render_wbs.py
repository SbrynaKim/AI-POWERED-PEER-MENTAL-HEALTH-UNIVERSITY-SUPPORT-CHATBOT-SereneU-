import base64
import requests
import os

mermaid_code = """
graph TD
    classDef main fill:#f9f9f9,stroke:#333,stroke-width:2px,color:#000,font-weight:bold;
    classDef phase fill:#e1f5fe,stroke:#01579b,stroke-width:2px,color:#01579b,font-weight:bold;
    classDef task fill:#ffffff,stroke:#333,stroke-width:1px,color:#333,font-size:12px;

    Root["AI Mental Health Chatbot (SereneU)"]:::main

    P1["Phase 1: Planning<br/>(Week 1-4)"]:::phase
    P2["Phase 2: Analysis<br/>(Week 5-8)"]:::phase
    P3["Phase 3: Design<br/>(Week 9-12)"]:::phase
    P4["Phase 4: Development<br/>(Week 13-20)"]:::phase
    P5["Phase 5: Testing<br/>(Week 21-24)"]:::phase
    P6["Phase 6: Deployment & Review<br/>(Week 25-28)"]:::phase

    Root --- P1
    Root --- P2
    Root --- P3
    Root --- P4
    Root --- P5
    Root --- P6

    P1 --- P1_1["Define project objectives and scope"]:::task
    P1_1 --- P1_2["Identify stakeholders and target users"]:::task
    P1_2 --- P1_3["Literature review: AI mental health chatbots"]:::task
    P1_3 --- P1_4["Gather requirements: Questionnaires/Interviews"]:::task

    P2 --- P2_1["Analyse questionnaire responses (63 responses)"]:::task
    P2_1 --- P2_2["Conduct interview with UPTM counselor"]:::task
    P2_2 --- P2_3["Develop use case diagrams and flowcharts"]:::task
    P2_3 --- P2_4["Finalize functional/non-functional requirements"]:::task

    P3 --- P3_1["Design UI wireframes (12 screens)"]:::task
    P3_1 --- P3_2["Create database schema (3 main tables)"]:::task
    P3_2 --- P3_3["Develop ERD and DFD diagrams"]:::task
    P3_3 --- P3_4["Design system architecture & security"]:::task

    P4 --- P4_1["Set up Flutter development environment"]:::task
    P4_1 --- P4_2["Implement user authentication (Firebase)"]:::task
    P4_2 --- P4_3["Develop mood tracking module"]:::task
    P4_3 --- P4_4["Integrate NLP API for chatbot"]:::task
    P4_4 --- P4_5["Sentiment analysis emergency trigger"]:::task
    P4_5 --- P4_6["Develop self-care activities module"]:::task
    P4_6 --- P4_7["Create counselor dashboard (Anonymized)"]:::task

    P5 --- P5_1["Conduct unit testing on components"]:::task
    P5_1 --- P5_2["Perform integration testing"]:::task
    P5_2 --- P5_3["Execute system testing scenarios"]:::task
    P5_3 --- P5_4["Complete client acceptance testing (Alpha)"]:::task
    P5_4 --- P5_5["User acceptance testing with 30 students (Beta)"]:::task

    P6 --- P6_1["Deploy application for pilot testing"]:::task
    P6_1 --- P6_2["Collect final user feedback"]:::task
    P6_2 --- P6_3["Document user manual"]:::task
    P6_3 --- P6_4["Prepare final report and presentation"]:::task
"""

# Encode the mermaid code
encoded = base64.b64encode(mermaid_code.strip().encode('utf-8')).decode('utf-8')
url = f"https://mermaid.ink/img/{encoded}"

print(f"Downloading from: {url}")
response = requests.get(url)
if response.status_code == 200:
    output_path = r"C:\Users\aa\.gemini\antigravity\brain\f16edca4-9000-494d-a2e7-9353db2daf10\artifacts\wbs_diagram.png"
    with open(output_path, "wb") as f:
        f.write(response.content)
    print(f"Success: Image saved to {output_path}")
else:
    print(f"Error: {response.status_code}")
    print(response.text)
