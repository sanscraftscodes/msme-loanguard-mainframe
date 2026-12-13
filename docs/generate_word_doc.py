import os
import docx
from docx import Document
from docx.shared import Inches, Pt, RGBColor
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import nsdecls, qn

def set_cell_background(cell, fill_color):
    tcPr = cell._tc.get_or_add_tcPr()
    tcPr.append(parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_color}"/>'))

def set_cell_margins(cell, top=100, bottom=100, left=150, right=150):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement('w:tcMar')
    for m, val in [('top', top), ('bottom', bottom), ('left', left), ('right', right)]:
        node = OxmlElement(f'w:{m}')
        node.set(qn('w:w'), str(val))
        node.set(qn('w:type'), 'dxa')
        tcMar.append(node)
    tcPr.append(tcMar)

def create_document(output_path):
    doc = Document()

    # Set margins
    for section in doc.sections:
        section.top_margin = Inches(0.75)
        section.bottom_margin = Inches(0.75)
        section.left_margin = Inches(0.75)
        section.right_margin = Inches(0.75)

    # Styles
    style_normal = doc.styles['Normal']
    style_normal.font.name = 'Calibri'
    style_normal.font.size = Pt(10.5)
    style_normal.font.color.rgb = RGBColor(0x22, 0x22, 0x22)

    # Title
    p_title = doc.add_paragraph()
    p_title.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_title.paragraph_format.space_before = Pt(0)
    p_title.paragraph_format.space_after = Pt(2)
    r_uni = p_title.add_run("VISHWAKARMA INSTITUTE OF TECHNOLOGY, PUNE-37\n")
    r_uni.bold = True
    r_uni.font.size = Pt(13)
    r_uni.font.color.rgb = RGBColor(0x00, 0x33, 0x66)
    
    r_dept = p_title.add_run("Department of Computer Engineering | AY: 2026-27 (Sem-1)\n")
    r_dept.font.size = Pt(10.5)
    r_dept.font.color.rgb = RGBColor(0x55, 0x55, 0x55)

    r_course = p_title.add_run("CS3112: Mainframe Technology (PEC-I) | Course Project Viva Guide\n")
    r_course.bold = True
    r_course.font.size = Pt(11)
    r_course.font.color.rgb = RGBColor(0x00, 0x55, 0x99)

    r_proj = p_title.add_run("MSME Loan Lifecycle Management with GST Underwriting, Invoice Reconciliation & NPA Early Warning\n")
    r_proj.bold = True
    r_proj.font.size = Pt(13)
    r_proj.font.color.rgb = RGBColor(0x99, 0x00, 0x00)

    # Metadata Box
    table_meta = doc.add_table(rows=2, cols=2)
    table_meta.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_meta.autofit = False
    for row in table_meta.rows:
        for cell in row.cells:
            cell.width = Inches(3.4)
            set_cell_background(cell, "F2F5F9")
            set_cell_margins(cell, 80, 80, 120, 120)

    table_meta.rows[0].cells[0].paragraphs[0].add_run("Student Name: ").bold = True
    table_meta.rows[0].cells[0].paragraphs[0].add_run("Sanskruti Sathe (Member 3)")
    table_meta.rows[0].cells[1].paragraphs[0].add_run("Roll No / PRN: ").bold = True
    table_meta.rows[0].cells[1].paragraphs[0].add_run("13  |  24138471")
    table_meta.rows[1].cells[0].paragraphs[0].add_run("Class & Div: ").bold = True
    table_meta.rows[1].cells[0].paragraphs[0].add_run("CS-DS (TY C1)")
    table_meta.rows[1].cells[1].paragraphs[0].add_run("Mentor: ").bold = True
    table_meta.rows[1].cells[1].paragraphs[0].add_run("Mrs. Madhura Sanap")

    doc.add_paragraph().paragraph_format.space_after = Pt(4)

    def add_heading_1(text):
        h = doc.add_paragraph()
        h.paragraph_format.space_before = Pt(12)
        h.paragraph_format.space_after = Pt(4)
        h.paragraph_format.keep_with_next = True
        run = h.add_run(text)
        run.bold = True
        run.font.size = Pt(13)
        run.font.color.rgb = RGBColor(0x00, 0x33, 0x66)
        return h

    def add_heading_2(text):
        h = doc.add_paragraph()
        h.paragraph_format.space_before = Pt(8)
        h.paragraph_format.space_after = Pt(2)
        h.paragraph_format.keep_with_next = True
        run = h.add_run(text)
        run.bold = True
        run.font.size = Pt(11)
        run.font.color.rgb = RGBColor(0x99, 0x00, 0x00)
        return h

    def add_bullet(p, bold_prefix, text):
        run_b = p.add_run(bold_prefix)
        run_b.bold = True
        p.add_run(text)
        p.paragraph_format.space_after = Pt(2)

    # 1. THE PROJECT IN SIMPLE ENGLISH
    add_heading_1("1. The Project in Simple English (The 'Big Picture')")
    p = doc.add_paragraph()
    p.add_run(
        "Imagine you run a small manufacturing factory in Pune that makes plastic parts (an MSME). You want to borrow "
        "Rs 25 Lakhs from a bank to buy a new machine. Traditionally, the bank asks for 3 years of audited tax papers and huge collateral "
        "(like pledging a house). Small businesses usually don't have these. However, every small business in India actively pays GST "
        "(Goods and Services Tax) every single month. When you buy raw materials and sell your plastic parts, everything is recorded on the Government GST portal.\n\n"
        "Our project, "
    )
    r_bold = p.add_run("MSME LoanGuard")
    r_bold.bold = True
    p.add_run(
        ", is an automated IBM Mainframe banking platform. It uses the business's real, verified GST sales data to approve the loan in minutes, "
        "creates their monthly EMI repayment schedule, automatically matches buyer-seller tax invoices to catch fraud and tax risks, and warns the bank "
    )
    r_highlight = p.add_run("81 days before a borrower misses an EMI!")
    r_highlight.bold = True
    r_highlight.font.color.rgb = RGBColor(0x00, 0x66, 0x00)

    # 2. FINTECH & BUSINESS WORDS EXPLAINED
    add_heading_1("2. Fintech & Banking Terms Explained (No Prior Knowledge Needed)")
    terms = [
        ("MSME (Micro, Small, Medium Enterprises): ", "Small businesses, factories, or local vendors (like auto part makers or textile shops) that power India's economy."),
        ("Underwriting: ", "The process where a bank evaluates an applicant's financial health to decide: 'Is it safe to give this person a loan, or will they run away with our money?'"),
        ("Credit Score / Underwriting Scorecard: ", "A marksheet out of 100 given to a borrower. Score >= 75 means Approved; 60-74 means Conditional; < 45 means Rejected."),
        ("GST (Goods and Services Tax): ", "A single indirect tax in India applied whenever goods or services are bought and sold."),
        ("GSTIN: ", "A 15-character unique tax ID given to every business in India (e.g., 27AABCV1234F1Z8, where 27 is Maharashtra, followed by 10-digit PAN)."),
        ("GSTR-1: ", "The sales return filed by a seller/supplier listing all sales invoices they issued that month."),
        ("GSTR-2B: ", "An auto-generated monthly tax statement sent to the buyer by the government portal showing all purchase invoices uploaded by their suppliers."),
        ("Purchase Register (PR): ", "The buyer's internal accounting ledger/notebook where their accountant notes: 'We bought Rs 5 Lakhs of steel from Supplier X.'"),
        ("ITC (Input Tax Credit): ", "The tax you already paid on raw materials that you can subtract from the tax you owe on finished goods so you don't pay double tax!"),
        ("Section 16(2)(aa) of CGST Act (Crucial Viva Point!): ", "A strict Indian tax law stating: A buyer CANNOT claim ITC if their supplier failed to upload the invoice in GSTR-1. If claimed illegally, the government sends tax notices with 18% penalty and freezes bank accounts!"),
        ("Reconciliation: ", "Cross-checking two independent lists (Buyer's Purchase Register vs Government GSTR-2B) to find mismatches, missing bills, or value discrepancies."),
        ("DPD (Days Past Due): ", "Number of days that have passed since an EMI payment was due. DPD = 0 means paid on time. DPD = 31 means 31 days late."),
        ("SMA (Special Mention Account): ", "Early stress buckets defined by RBI: SMA-0 (1-30 days late), SMA-1 (31-60 days late), SMA-2 (61-90 days late)."),
        ("NPA (Non-Performing Asset): ", "A bad loan where payment is overdue for 91 days or more. The bank considers it a default."),
        ("Provisioning: ", "Money that RBI forces the bank to lock aside in a safety vault to cover potential losses if a stressed borrower defaults."),
        ("Circular Trading (Bogus Billing Fraud): ", "Fake billing where Company A sells to B, and B sells back to A with no real goods moving, just to artificially inflate revenue and cheat banks.")
    ]
    for term, desc in terms:
        p = doc.add_paragraph(style='List Bullet')
        add_bullet(p, term, desc)

    # 3. WHY MAINFRAMES?
    add_heading_1("3. Why Did We Use IBM Mainframe Technology?")
    p = doc.add_paragraph()
    p.add_run(
        "Why couldn't this be done in Python, Node.js, or MySQL? Why use IBM z/OS Mainframes?\n"
    )
    m_points = [
        ("Massive Transaction Volume: ", "Banks process millions of transactions every night. Mainframes process 70% of the world's commercial transactions with 99.999% uptime."),
        ("Packed Decimal (COMP-3) Math: ", "Regular computers use binary floating-point numbers which create tiny rounding errors (e.g. 0.1 + 0.2 = 0.30000000000000004). In banking, every single paisa must balance. Mainframe COBOL uses exact decimal math."),
        ("Linear Time O(N) Batch Processing: ", "By sorting records with DFSORT and doing a sequential match-merge, we reconcile 20,000+ invoices in seconds without locking databases."),
        ("ACID & Security (RACF): ", "Mainframe SAF/RACF ensures unauthorized users cannot alter loan accounts or approve their own loans.")
    ]
    for b_title, b_desc in m_points:
        p = doc.add_paragraph(style='List Bullet')
        add_bullet(p, b_title, b_desc)

    # 4. HOW WE DEVELOPED & ACCESSED THE MAINFRAME
    add_heading_1("4. How Did We Develop & Access the Mainframe? (Tools & Setup)")
    tools = [
        ("VS Code + Zowe Explorer: ", "We wrote our COBOL and JCL code in modern VS Code on our laptops and used the Zowe extension to submit jobs, upload datasets, and inspect spool output on z/OS."),
        ("Crypto Term / TN3270 Terminal: ", "The traditional green-screen 3270 terminal emulator used to logon to TSO/ISPF, run REXX scripts, and execute operator commands."),
        ("JES2 (Job Entry Subsystem): ", "The mainframe component that accepts our submitted JCL jobs, queues them, executes them, and stores the printed log output (spool)."),
        ("CreditLens Dashboard (Localhost:5173): ", "A modern React web dashboard we built to display mainframe loan accounts, GST reconciliation numbers, and alert cases to bank managers.")
    ]
    for t_name, t_desc in tools:
        p = doc.add_paragraph(style='List Bullet')
        add_bullet(p, t_name, t_desc)

    # 5. HIGH-LEVEL PROJECT WORKFLOW
    add_heading_1("5. End-to-End Project Workflow (The 5-Step Pipeline)")
    steps = [
        ("Step 1: Application Intake & GST Check (Member 1 - Rehan): ", "The MSME submits an application. Program LNAPPVAL checks if PAN format is valid and amount is within limits. GSTINCHK verifies GSTIN Modulus-36 checksum. UWSCORE scores them out of 100 based on past sales and approves/rejects."),
        ("Step 2: Loan Servicing & Repayment (Member 2 - Ritika): ", "LNSCHED builds the monthly EMI repayment schedule. LNDISB verifies KYC and disburses funds into LOAN_ACCOUNT. LNREPAY reads payments and pays off fees, interest, and principal in strict waterfall order."),
        ("Step 3: GST Invoice Reconciliation & Fraud Check (Member 3 - Sanskruti / USER): ", "INVNORM standardizes invoice numbers and builds a 46-byte key. GSTRECON compares buyer's purchase bills with GSTR-2B government feed. ITCRISK calculates illegal ITC at risk. CIRCCHK detects circular bogus billing."),
        ("Step 4: Asset Classification & Early Warning (Member 4 - Umesh): ", "DPDCLS computes how many days late the loan is and classifies it into STD, SMA-0, SMA-1, SMA-2, or NPA. PROVCALC reserves safety money. EWSENG combines 7 risk signals (including Member 3's GST risk) to raise Green/Amber/Red early warnings."),
        ("Step 5: Master Batch Control & Audit (Member 5 - Dhruv): ", "PARMLOAD sets the banking business date. AUDITGEN creates an unchangeable audit log. CTRLCHK verifies that Opening Loan Balance + Disbursements - Repayments = Closing Balance with zero-paisa error.")
    ]
    for s_title, s_desc in steps:
        p = doc.add_paragraph(style='List Bullet')
        add_bullet(p, s_title, s_desc)

    # 6. MEMBER-WISE WORK DIVISION (SUMMARY)
    add_heading_1("6. Member-Wise Work Distribution Summary")
    table_team = doc.add_table(rows=6, cols=5)
    table_team.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_team.autofit = False
    headers = ["Member", "Roll", "Name", "Assigned Subsystem", "Programs Owned"]
    col_widths = [Inches(1.0), Inches(0.6), Inches(1.3), Inches(2.2), Inches(1.7)]
    for i, h_text in enumerate(headers):
        cell = table_team.rows[0].cells[i]
        cell.width = col_widths[i]
        set_cell_background(cell, "003366")
        p = cell.paragraphs[0]
        run = p.add_run(h_text)
        run.bold = True
        run.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)
        run.font.size = Pt(9.5)

    team_data = [
        ("Member 1", "07", "Rehan Khan", "Intake, GST Ingestion & Underwriting", "LNAPPVAL, GSTINCHK, GSTINGST, UWSCORE"),
        ("Member 2", "09", "Ritika Rambhad", "Loan Servicing & Amortization", "LNJOIN, LNSCHED, LNDISB, LNREPAY, DATEUTIL"),
        ("Member 3", "13", "Sanskruti Sathe (USER)", "GST Recon, Supplier Risk & Circular Check", "INVNORM, GSTRECON, ITCRISK, CIRCCHK, M3AUDIT"),
        ("Member 4", "17", "Umesh Shinde", "Asset Quality, Provisioning & EWS", "DPDCLS, PROVCALC, EWSENG, ALRTMGR"),
        ("Member 5", "66", "Dhruv Shah", "Master Orchestration, Audit & Pipeline Control", "PARMLOAD, AUDITGEN, RPTGEN, CTRLCHK")
    ]
    for row_idx, data in enumerate(team_data, start=1):
        row = table_team.rows[row_idx]
        bg = "FFF3CD" if "USER" in data[2] else ("FFFFFF" if row_idx % 2 == 1 else "F9F9F9")
        for col_idx, text in enumerate(data):
            cell = row.cells[col_idx]
            cell.width = col_widths[col_idx]
            set_cell_background(cell, bg)
            set_cell_margins(cell, 60, 60, 80, 80)
            p = cell.paragraphs[0]
            run = p.add_run(text)
            run.font.size = Pt(9)
            if "USER" in data[2]:
                run.bold = True

    doc.add_paragraph().paragraph_format.space_after = Pt(4)

    # 7. MEMBER 3 DEEP DIVE (SANSKRUTI SATHE - ROLL 13)
    add_heading_1("7. Member 3 Deep Dive (Sanskruti Sathe - Roll 13)")
    p = doc.add_paragraph()
    p.add_run(
        "You are Member 3. Your entire module is dedicated to "
    )
    p.add_run("GST Invoice Reconciliation, ITC at Risk Calculation, Supplier Compliance Scoring, and Circular Trading Detection").bold = True
    p.add_run(". Here is everything you need to know about your 5 COBOL files, your datasets, formulas, and screens:")

    add_heading_2("7.1 Your 5 COBOL Programs & What Each One Does")
    m3_progs = [
        ("1. INVNORM.cbl (Invoice Normalizer): ", 
         "Different accountants write invoice numbers differently (e.g. 'INV/2026-27/0042' vs 'inv-42'). "
         "INVNORM reads the raw invoice number byte-by-byte, strips all slashes (/), dashes (-), dots, and spaces, converts letters to uppercase, "
         "and creates a clean 16-character string. Then it builds the 46-byte matching key by joining: "
         "Recipient GSTIN (15 chars) + Supplier GSTIN (15 chars) + Normalized Invoice Number (16 chars) = 46 bytes!"),

        ("2. GSTRECON.cbl (2-Pass Match-Merge Engine): ", 
         "This is the heart of your module! It reads two pre-sorted files: the Buyer's Purchase Register (PRIN) and the Government GSTR-2B statement (GSTRIN). "
         "It compares their 46-byte keys:\n"
         "  • If Keys Match: Checks if amount matches. If YES -> MATCHED (Zero risk). If NO -> VAL_MISMATCH (Tax variance is at risk).\n"
         "  • If PR-KEY < GSTR-KEY: Invoice exists in buyer's notebook, but MISSING in GSTR-2B! This means the supplier never filed GSTR-1. "
         "Under Section 16(2)(aa), the buyer cannot claim this tax credit. STATUS = MISSING_2B, and 100% of the tax amount is flagged as Hard ITC at Risk!\n"
         "  • If PR-KEY > GSTR-KEY: Invoice is in GSTR-2B, but missing in buyer's notebook -> MISSING_PR."),

        ("3. ITCRISK.cbl (Supplier Risk Scorer & Report RPT301): ", 
         "Reads the reconciliation results and aggregates exceptions per supplier. If a supplier has a cancelled GST registration, risk score is immediately 100 (HIGH). "
         "Otherwise, it computes: Mismatch Rate (%) = (Mismatched Invoices * 100) / Total Invoices. "
         "Score >= 60 is HIGH Risk, 30-59 is MEDIUM Risk, < 30 is LOW Risk. It generates the formal 132-column report RPT301."),

        ("4. CIRCCHK.cbl (Circular Trading Detector & Report RPT302): ", 
         "Detects fake billing between two companies (A and B). It checks sales from A to B and sales from B to A. "
         "If both exist, it calculates the variance ratio: (|Turnover_AB - Turnover_BA| * 100) / Max(Turnover_AB, Turnover_BA). "
         "If the difference is 10% or less, it flags the pair as a CIRCULAR TRADING CANDIDATE because real commercial businesses do not sell back the exact same value of goods! Generates report RPT302."),

        ("5. M3AUDIT.cbl (Cross-Module Ledger Auditor): ", 
         "An integration subprogram that validates Member 2's loan master (LOAN_ACCOUNT) and schedule records to ensure field counts match and no corrupted data enters Phase 3.")
    ]
    for p_name, p_desc in m3_progs:
        p = doc.add_paragraph(style='List Bullet')
        add_bullet(p, p_name, p_desc)

    add_heading_2("7.2 The 46-Byte Matching Key Explained")
    p = doc.add_paragraph()
    p.add_run(
        "Why did you choose a 46-byte key? Because an invoice number like '001' is not unique across India. "
        "To make every invoice globally unique in mainframe batch, you combined:\n"
        "  1. Recipient GSTIN: 15 Characters (State Code 2 + PAN 10 + Entity 1 + 'Z' + Checksum 1)\n"
        "  2. Supplier GSTIN: 15 Characters\n"
        "  3. Normalized Invoice Number: 16 Characters\n"
        "  Total Key Length = 15 + 15 + 16 = 46 Bytes!\n"
        "DFSORT sorts both files by this 46-byte key (SORT FIELDS=(1,46,CH,A)), allowing GSTRECON to merge them in a single pass in linear O(N) time!"
    )

    add_heading_2("7.3 Mathematical Formulas Used in Member 3")
    formulas = [
        ("1. ITC at Risk (Section 16(2)(aa)): ", "If Status = MISSING_2B, ITC_at_Risk = 100% of claimed Tax Amount.\nIf Status = VAL_MISMATCH, ITC_at_Risk = |PR_Tax_Amount - GSTR_Tax_Amount|."),
        ("2. Supplier Compliance Score: ", "Score = (Mismatched Invoices * 100) / Total Invoices (or 100 if Supplier GST registration cancelled)."),
        ("3. Circular Trading Bilateral Variance Ratio: ", "Ratio (%) = (|Turnover_AB - Turnover_BA| * 100) / Max(Turnover_AB, Turnover_BA). Flagged if Ratio <= 10.00%."),
        ("4. Reconciliation Conservation Equation: ", "Total PR Invoices = Matched + Val_Mismatch + Prd_Mismatch + Missing_2B.")
    ]
    for f_name, f_desc in formulas:
        p = doc.add_paragraph(style='List Bullet')
        add_bullet(p, f_name, f_desc)

    add_heading_2("7.4 What Shows on the Dashboard for Member 3?")
    p = doc.add_paragraph()
    p.add_run(
        "When the examiner asks you to show the dashboard on localhost (http://localhost:5173/):\n"
        "• Screen 1: GST Recon (/gst-recon): Shows the results of GSTRECON.cbl: Total PR Invoices (20,000), GSTR-2B Invoices (19,850), "
        "Matched Invoices (18,200), Missing in 2B (1,800), Value Mismatches (350), and Total Hard ITC at Risk (Rs 42,50,000.00)!\n"
        "• Screen 2: Supplier Risk (/supplier-risk): Allows the risk officer to type a Supplier GSTIN (e.g. 27AAACS1234E1Z5). "
        "It queries ITCRISK.cbl results and displays Supplier Compliance Score (74/100), Mismatch %, and Risk Tier (HIGH RISK badge in red)."
    )

    # 8. SYLLABUS MAPPING TABLE
    add_heading_1("8. Mapping of Project Files & Concepts to CS3112 Syllabus")
    p = doc.add_paragraph()
    p.add_run(
        "Here is how your project files map directly to each unit of your VIT Mainframe Technology syllabus. "
        "Use this during viva to prove you implemented actual course objectives!"
    )
    
    table_syl = doc.add_table(rows=8, cols=3)
    table_syl.alignment = WD_TABLE_ALIGNMENT.CENTER
    table_syl.autofit = False
    syl_headers = ["Syllabus Unit", "Course Concepts", "How Implemented in Our Project & Member 3"]
    syl_widths = [Inches(1.5), Inches(2.2), Inches(3.1)]
    for i, h_text in enumerate(syl_headers):
        cell = table_syl.rows[0].cells[i]
        cell.width = syl_widths[i]
        set_cell_background(cell, "003366")
        p = cell.paragraphs[0]
        run = p.add_run(h_text)
        run.bold = True
        run.font.color.rgb = RGBColor(0xFF, 0xFF, 0xFF)
        run.font.size = Pt(9.5)

    syl_rows = [
        ("Unit 1: IBM Z Hardware & Architecture", "IBM z16, z15, CPU, Memory, I/O channels, High Availability", "Project architecture is designed for IBM z/OS enterprise batch windows running overnight financial EOD processing with zero downtime."),
        ("Unit 2: Enterprise Computing Roles", "Application Developer, DBA, Storage Admin, SysProg, DevOps", "Team role distribution: Member 3 acted as Application Programmer & Risk Architect; Member 5 as SysProg & Automation lead."),
        ("Unit 3: z/OS Introduction", "Flagship OS, z/OS architecture, security, networking", "All 20 COBOL batch programs compile under IBM Enterprise COBOL for z/OS 6.3 with SAF/RACF role security simulation."),
        ("Unit 4: Access & Datasets", "TSO, ISPF, SDSF, TN3270, Sequential, VSAM KSDS, DFSORT, IDCAMS", "DFSORT sorted our 46-byte matching key in PRCM3K; VSAM KSDS stores LOAN_ACCOUNT and ALERT_MASTER; sequential FB datasets store invoices; IDCAMS defines clusters."),
        ("Unit 5: OS Environment & JCL", "JCL (JOB, EXEC, DD), DISP=(NEW,CATLG,DELETE), COND codes, JES2", "Member 3 created JCL jobs PRCM3K, PRCM3R, PRCM3S with COND=(4,LT) to skip downstream steps if sorting fails; DD statements map RAWINV, NORMINV, RECONOUT."),
        ("Unit 6: Mainframe Programming", "COBOL: Level 01-49, 77, 88, COMP-3 packed decimal, PERFORM UNTIL, OCCURS tables, REXX", "INVNORM and GSTRECON use level numbers 01, 05, 10; PIC 9(9)V99 COMP-3 for paisa accuracy; OCCURS 500 for supplier lookup; REXX script RECONSUM.rexx verifies counts."),
        ("Laboratory Assignments", "1) JCL Dataset Ops & Job Submit\n2) COND code handling\n3) COBOL Sequential & VSAM\n4) Precise byte alignment", "Project encompasses all 4 lab assignments: exact byte-aligned copybooks (46-byte key), return codes 0/4/8/12, sequential match-merge, and automated REXX verification.")
    ]
    for row_idx, data in enumerate(syl_rows, start=1):
        row = table_syl.rows[row_idx]
        for col_idx, text in enumerate(data):
            cell = row.cells[col_idx]
            cell.width = syl_widths[col_idx]
            set_cell_background(cell, "FFFFFF" if row_idx % 2 == 1 else "F9F9F9")
            set_cell_margins(cell, 50, 50, 70, 70)
            p = cell.paragraphs[0]
            run = p.add_run(text)
            run.font.size = Pt(8.5)

    doc.add_paragraph().paragraph_format.space_after = Pt(4)

    # 9. VIVA CHEAT SHEET FOR SANSKRUTI
    add_heading_1("9. Viva Voce Cheat Sheet: Top 10 Questions for Sanskruti (Full Marks)")
    qas = [
        ("Q1: Tell me what your role was in this project.",
         "Answer: 'Ma'am, I am Member 3, Sanskruti Sathe. I developed Phase 3: GST Invoice Reconciliation and Supplier Risk Analysis. "
         "I built 4 COBOL programs—INVNORM, GSTRECON, ITCRISK, and CIRCCHK—along with M3AUDIT and a REXX verification script. "
         "My module matches purchase invoices against government GSTR-2B data to detect tax credit risks under Section 16(2)(aa) and catches circular trading fraud.'"),

        ("Q2: Why did you construct a 46-byte matching key in INVNORM.cbl?",
         "Answer: 'Because invoice numbers across different companies are not unique and contain spaces and dashes. "
         "INVNORM strips special characters and builds a composite key: Recipient GSTIN (15 chars) + Supplier GSTIN (15 chars) + Normalized Invoice Number (16 chars) = 46 bytes. "
         "This guarantees every invoice across India is globally unique and allows DFSORT to sort them for linear O(N) matching.'"),

        ("Q3: What is Section 16(2)(aa) of the CGST Act?",
         "Answer: 'Under Indian GST law, a buyer can only claim Input Tax Credit if the supplier has filed GSTR-1 and the invoice appears in the buyer's GSTR-2B statement. "
         "If the supplier fails to file, the buyer's ITC is disallowed with 18% penalty. GSTRECON flags this as MISSING_2B and calculates the exact rupee amount of Hard ITC at Risk.'"),

        ("Q4: Walk me through the match-merge logic in GSTRECON.cbl.",
         "Answer: 'Both files are pre-sorted by the 46-byte key. GSTRECON reads one record from each:\n"
         "• If PR-KEY = GSTR-KEY: Checks amount. If equal -> MATCHED (Zero risk). If different -> VAL_MISMATCH.\n"
         "• If PR-KEY < GSTR-KEY: Invoice exists in buyer's books but missing in GSTR-2B -> MISSING_2B (100% ITC at risk!).\n"
         "• If PR-KEY > GSTR-KEY: Invoice exists in GSTR-2B but not in buyer's books -> MISSING_PR.'"),

        ("Q5: What is the time complexity of your reconciliation?",
         "Answer: 'It is strictly linear O(N + M). Because DFSORT sorts both files beforehand, GSTRECON processes both files in a single pass without any nested loops or table scans.'"),

        ("Q6: How does CIRCCHK.cbl detect circular trading?",
         "Answer: 'Circular trading is when shell companies issue fake invoices back and forth to inflate sales. "
         "CIRCCHK checks bilateral turnover between Entity A and Entity B. If both sell to each other, it calculates: "
         "Variance Ratio = (|Turnover_AB - Turnover_BA| * 100) / Max(Turnover_AB, Turnover_BA). "
         "If the difference is 10% or less, it flags the pair as a Circular Trading Candidate because genuine commercial businesses do not sell back the exact same value!'"),

        ("Q7: How does your module connect to Member 4's Early Warning System (EWS)?",
         "Answer: 'Member 4's program EWSENG calculates a 7-signal risk score. I directly feed 3 of those 7 signals: "
         "Recon Mismatch Rate (15% weight), ITC at Risk Amount (15% weight), and Circular Trading Flag (10% weight). "
         "That means Member 3 provides 40% of the bank's Early Warning intelligence, catching borrower distress 81 days before a missed EMI!'"),

        ("Q8: What return codes do your programs emit?",
         "Answer: 'INVNORM gives RC 0 on success, RC 12 on file error. GSTRECON gives RC 0 if all invoices match, or RC 4 if mismatches/missing invoices are found (warning code to trigger risk analysis). ITCRISK and CIRCCHK return RC 0.'"),

        ("Q9: What dataset types did you use in Mainframe?",
         "Answer: 'We used Sequential Fixed Block (FB) datasets with LRECL 120 and 512 for invoice feeds and reconciliation output, and VSAM KSDS (Key-Sequenced Data Sets) for keyed files like loan accounts and alert tables.'"),

        ("Q10: What did your REXX script RECONSUM.rexx do?",
         "Answer: 'It reads the reconciliation summary record M3SUM and mathematically checks that: Total Invoices = Matched + Missing_2B + Val_Mismatch + Prd_Mismatch. If balanced, it outputs PASS; if not, it raises an error.'")
    ]
    for q_text, a_text in qas:
        p = doc.add_paragraph()
        p.paragraph_format.space_before = Pt(4)
        p.paragraph_format.space_after = Pt(2)
        r_q = p.add_run(q_text + "\n")
        r_q.bold = True
        r_q.font.color.rgb = RGBColor(0x99, 0x00, 0x00)
        p.add_run(a_text)

    # Save
    doc.save(output_path)
    print(f"Document successfully created at: {output_path}")

if __name__ == '__main__':
    doc_path = r"c:\Users\hp\Downloads\MSME-LoanGuard-M1-M2_integrated\MSME-LoanGuard-M1-M2_integrated\docs\MSME_LoanGuard_Viva_Guide_Member3_Sanskruti.docx"
    create_document(doc_path)
