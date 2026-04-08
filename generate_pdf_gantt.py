from fpdf import FPDF

class GanttPDF(FPDF):
    def header(self):
        self.set_font('Helvetica', 'B', 16)
        self.set_text_color(51, 65, 85)
        self.cell(0, 10, 'Project Timeline: Gantt Chart', 0, 1, 'C')
        self.ln(5)

    def draw_gantt_row(self, label, start, end, phase=False):
        # Text Column
        self.set_font('Helvetica', 'B' if phase else '', 8)
        self.set_text_color(15, 23, 42)
        bg = [241, 245, 249] if phase else [255, 255, 255]
        self.set_fill_color(*bg)
        self.cell(45, 6, f" {label}", 1, 0, 'L', fill=True)
        
        # Grid Columns (W1-W24)
        for w in range(1, 25):
            is_active = (start <= w <= end)
            if is_active:
                if phase:
                    self.set_fill_color(37, 99, 235) # Blue-600
                else:
                    self.set_fill_color(56, 189, 248) # Sky-400
            else:
                self.set_fill_color(255, 255, 255)
            
            self.cell(9, 6, '', 1, 0, 'C', fill=True)
        self.ln()

def generate_pdf():
    pdf = GanttPDF(orientation='L', unit='mm', format='A4')
    pdf.add_page()
    
    # Legend
    pdf.set_font('Helvetica', 'I', 8)
    pdf.set_text_color(100, 116, 139)
    pdf.cell(0, 5, 'Status: All Tasks Completed  |  Units: 24-Week Academic Calendar (W1-W24)', 0, 1, 'R')
    pdf.ln(2)

    # Table Header (Weeks)
    pdf.set_font('Helvetica', 'B', 8)
    pdf.set_fill_color(226, 232, 240)
    pdf.cell(45, 8, ' Task Description', 1, 0, 'C', fill=True)
    for i in range(1, 25):
        pdf.cell(9, 8, f'W{i}', 1, 0, 'C', fill=True)
    pdf.ln()

    tasks = [
        ("Phase 1: Planning", 1, 4, True),
        ("1.1 Define objectives and scope", 1, 1, False),
        ("1.2 Identify stakeholders", 1, 2, False),
        ("1.3 Literature review", 2, 3, False),
        ("1.4 Gather requirements", 3, 4, False),
        ("Phase 2: Analysis", 5, 8, True),
        ("2.1 Analyse questionnaires (63 res)", 5, 6, False),
        ("2.2 Conduct counselor interview", 5, 5, False),
        ("2.3 Develop diagrams & flowcharts", 6, 7, False),
        ("2.4 Finalize requirements", 7, 8, False),
        ("Phase 3: Design", 9, 12, True),
        ("3.1 Design UI wireframes (12 scr)", 9, 10, False),
        ("3.2 Create database schema", 10, 10, False),
        ("3.3 Develop ERD and DFD", 10, 11, False),
        ("3.4 Design architecture & security", 11, 12, False),
        ("Phase 4: Development", 13, 20, True),
        ("4.1 Setup Flutter environment", 13, 13, False),
        ("4.2 Implement Firebase Auth", 13, 14, False),
        ("4.3 Develop mood tracking module", 14, 15, False),
        ("4.4 Integrate NLP API (Chatbot)", 15, 17, False),
        ("4.5 Implement sentiment trigger", 16, 17, False),
        ("4.6 Develop self-care module", 17, 18, False),
        ("4.7 Create counselor dashboard", 18, 20, False),
        ("Phase 5: Testing", 21, 24, True),
        ("5.1 Unit testing", 21, 21, False),
        ("5.2 Integration testing", 21, 22, False),
        ("5.3 System testing", 22, 22, False),
        ("5.4 Alpha testing (Client)", 23, 23, False),
        ("5.5 Beta testing (55 students)", 23, 24, False),
        ("5.6 Final report and presentation", 24, 24, False),
    ]

    for label, start, end, is_phase in tasks:
        pdf.draw_gantt_row(label, start, end, is_phase)

    output_path = "C:/Users/aa/.gemini/antigravity/brain/6146dfb7-4c66-4315-8457-583af19dd884/artifacts/Project_Gantt_Chart.pdf"
    pdf.output(output_path)
    print(f"Success: PDF saved to {output_path}")

if __name__ == "__main__":
    generate_pdf()
