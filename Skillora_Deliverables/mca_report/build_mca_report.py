# -*- coding: utf-8 -*-
"""
Builds Skillora_MCA_Project_Report.docx and converts it to PDF via Microsoft Word COM.
Follows Project_Report_Guidelines_.pdf + all user override rules:
  - A4 (210 x 297 mm), margins T=25, B=25, L=35, R=25 mm
  - Times New Roman 12 pt, 1.15 spacing, 10 mm paragraph indent
  - Declaration & Certificate: double spacing, heading 70 mm from top
  - Abstract: single spacing (<=4 pp); Acknowledgement: single spacing (<=1 p)
  - Chapter heading: 50 mm from top
  - Page numbers bottom centre, 15 mm from bottom (Roman prelims, i unprinted; Arabic from Ch. 1)
  - Table captions ABOVE, Figure captions BELOW
  - References alphabetical, numbered, 11 pt
  - Appendices I..VIII with local numbering
"""
import os
import json
import sys
from docx import Document
from docx.shared import Mm, Pt, RGBColor, Inches
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_LINE_SPACING
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_TABLE_ALIGNMENT, WD_ALIGN_VERTICAL
from docx.oxml import OxmlElement, parse_xml
from docx.oxml.ns import qn, nsdecls

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import chapters_data as D
from chapters_data import TABLES_CH2, TABLES_CH3, TABLES_CH4, TABLES_CH5, TABLES_CH6

OUT_DIR = r"c:\Users\lenovo\Desktop\salesforce\Skillora_Deliverables"
WORK_DIR = os.path.join(OUT_DIR, "mca_report")
DIAG_DIR = os.path.join(WORK_DIR, "diagrams")
SHOT_DIR = os.path.join(WORK_DIR, "screenshots")
META_JSON = os.path.join(WORK_DIR, "metadata_inventory.json")
SKILLORA_SRC = r"c:\Users\lenovo\Desktop\salesforce\SkilloraProject\force-app\main\default"

DOCX_OUT = os.path.join(OUT_DIR, "Skillora_MCA_Project_Report.docx")
PDF_OUT = os.path.join(OUT_DIR, "Skillora_MCA_Project_Report.pdf")

NAVY_HEX = "0B1F3A"
BLUE_HEX = "1D4ED8"
LIGHT_HEX = "F1F5F9"
ALT_HEX = "F8FAFC"
BORDER_HEX = "CBD5E1"
WARN_BG = "FEF3C7"
NAVY = RGBColor(0x0B, 0x1F, 0x3A)
BLACK = RGBColor(0x00, 0x00, 0x00)
GRAY = RGBColor(0x47, 0x55, 0x69)

with open(META_JSON, "r", encoding="utf-8") as f:
    META = json.load(f)


def set_run_font(run, name="Times New Roman", size=12, bold=False, italic=False, color=BLACK):
    run.font.name = name
    rPr = run._r.get_or_add_rPr()
    rFonts = rPr.find(qn("w:rFonts"))
    if rFonts is None:
        rFonts = OxmlElement("w:rFonts")
        rPr.insert(0, rFonts)
    for attr in ("w:ascii", "w:hAnsi", "w:cs", "w:eastAsia"):
        rFonts.set(qn(attr), name)
    run.font.size = Pt(size)
    run.bold = bold
    run.italic = italic
    run.font.color.rgb = color


def set_cell_shading(cell, fill_hex):
    tcPr = cell._tc.get_or_add_tcPr()
    shd = parse_xml(f'<w:shd {nsdecls("w")} w:fill="{fill_hex}"/>')
    tcPr.append(shd)


def set_cell_margins(cell, top=60, bottom=60, left=100, right=100):
    tcPr = cell._tc.get_or_add_tcPr()
    tcMar = OxmlElement("w:tcMar")
    for m, val in [("top", top), ("bottom", bottom), ("left", left), ("right", right)]:
        node = OxmlElement(f"w:{m}")
        node.set(qn("w:w"), str(val))
        node.set(qn("w:type"), "dxa")
        tcMar.append(node)
    tcPr.append(tcMar)


def set_table_borders(table, color=BORDER_HEX, sz="4"):
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'<w:top w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'<w:bottom w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'<w:left w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'<w:right w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'<w:insideH w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'<w:insideV w:val="single" w:sz="{sz}" w:space="0" w:color="{color}"/>'
        f'</w:tblBorders>'
    )
    tblPr.append(borders)


def remove_table_borders(table):
    tblPr = table._tbl.tblPr
    borders = parse_xml(
        f'<w:tblBorders {nsdecls("w")}>'
        f'<w:top w:val="none"/><w:bottom w:val="none"/>'
        f'<w:left w:val="none"/><w:right w:val="none"/>'
        f'<w:insideH w:val="none"/><w:insideV w:val="none"/>'
        f'</w:tblBorders>'
    )
    tblPr.append(borders)


def set_page_number_format(section, fmt="decimal", start=1):
    sectPr = section._sectPr
    pgNumType = sectPr.find(qn("w:pgNumType"))
    if pgNumType is None:
        pgNumType = OxmlElement("w:pgNumType")
        sectPr.append(pgNumType)
    pgNumType.set(qn("w:fmt"), fmt)
    pgNumType.set(qn("w:start"), str(start))


def add_field(paragraph, field_text, size=11, bold=False, name="Times New Roman"):
    run = paragraph.add_run()
    set_run_font(run, name=name, size=size, bold=bold)
    fldChar1 = parse_xml(rf'<w:fldChar {nsdecls("w")} w:fldCharType="begin"/>')
    instrText = parse_xml(rf'<w:instrText {nsdecls("w")} xml:space="preserve"> {field_text} </w:instrText>')
    fldChar2 = parse_xml(rf'<w:fldChar {nsdecls("w")} w:fldCharType="separate"/>')
    fldChar3 = parse_xml(rf'<w:fldChar {nsdecls("w")} w:fldCharType="end"/>')
    run._r.append(fldChar1)
    run._r.append(instrText)
    run._r.append(fldChar2)
    run._r.append(fldChar3)


def configure_section(section, footer_fmt="decimal", start=1, suppress_first_footer=False):
    section.page_width = Mm(210)
    section.page_height = Mm(297)
    section.top_margin = Mm(25)
    section.bottom_margin = Mm(25)
    section.left_margin = Mm(35)
    section.right_margin = Mm(25)
    section.header_distance = Mm(12)
    section.footer_distance = Mm(15)
    section.different_first_page_header_footer = suppress_first_footer
    section.header.is_linked_to_previous = False
    section.footer.is_linked_to_previous = False
    section.first_page_header.is_linked_to_previous = False
    section.first_page_footer.is_linked_to_previous = False
    set_page_number_format(section, fmt=footer_fmt, start=start)

    # Bottom center page number (no punctuation)
    fp = section.footer.paragraphs[0]
    fp.alignment = WD_ALIGN_PARAGRAPH.CENTER
    fp.paragraph_format.space_before = Pt(0)
    fp.paragraph_format.space_after = Pt(0)
    add_field(fp, "PAGE", size=11)

    if suppress_first_footer:
        section.first_page_footer.paragraphs[0].text = ""


def add_p(doc, text="", size=12, bold=False, italic=False, align=WD_ALIGN_PARAGRAPH.JUSTIFY,
          line_spacing=1.15, space_before=0, space_after=6, first_indent_mm=10, color=BLACK, keep_with_next=False):
    p = doc.add_paragraph()
    p.alignment = align
    pf = p.paragraph_format
    pf.line_spacing = line_spacing
    pf.space_before = Pt(space_before)
    pf.space_after = Pt(space_after)
    pf.first_line_indent = Mm(first_indent_mm) if first_indent_mm else Mm(0)
    pf.keep_with_next = keep_with_next
    if text:
        r = p.add_run(text)
        set_run_font(r, size=size, bold=bold, italic=italic, color=color)
    return p


def add_bullet(doc, lead, body):
    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
    pf = p.paragraph_format
    pf.line_spacing = 1.15
    pf.left_indent = Mm(15)
    pf.first_line_indent = Mm(-5)
    pf.space_after = Pt(4)
    r0 = p.add_run("•  ")
    set_run_font(r0, size=12, bold=True)
    if lead:
        r1 = p.add_run(lead + " ")
        set_run_font(r1, size=12, bold=True)
    r2 = p.add_run(body)
    set_run_font(r2, size=12)
    return p


def add_chapter_heading(doc, number, title, first_in_section=False):
    if not first_in_section:
        doc.add_page_break()
    # Top margin is 25 mm -> space_before 25 mm places heading at 50 mm from top edge
    p1 = doc.add_paragraph(style="Heading 1")
    p1.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p1.paragraph_format.space_before = Mm(25)
    p1.paragraph_format.space_after = Pt(6)
    p1.paragraph_format.line_spacing = 1.15
    p1.paragraph_format.first_line_indent = Mm(0)
    p1.paragraph_format.keep_with_next = True
    r1 = p1.add_run(f"CHAPTER {number}\n{title.upper()}")
    set_run_font(r1, size=16, bold=True, color=NAVY)
    p_sp = doc.add_paragraph()
    p_sp.paragraph_format.space_before = Pt(0)
    p_sp.paragraph_format.space_after = Pt(18)
    p_sp.paragraph_format.keep_with_next = True


def add_appendix_heading(doc, roman, title):
    doc.add_page_break()
    p1 = doc.add_paragraph(style="Heading 1")
    p1.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p1.paragraph_format.space_before = Mm(25)
    p1.paragraph_format.space_after = Pt(14)
    p1.paragraph_format.line_spacing = 1.15
    p1.paragraph_format.first_line_indent = Mm(0)
    p1.paragraph_format.keep_with_next = True
    r1 = p1.add_run(f"APPENDIX {roman}\n{title.upper()}")
    set_run_font(r1, size=14, bold=True, color=NAVY)


def add_h2(doc, text):
    p = doc.add_paragraph(style="Heading 2")
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(14)
    p.paragraph_format.space_after = Pt(5)
    p.paragraph_format.line_spacing = 1.15
    p.paragraph_format.first_line_indent = Mm(0)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text.upper())
    set_run_font(r, size=12, bold=True, color=NAVY)
    return p


def add_h3(doc, text):
    p = doc.add_paragraph(style="Heading 3")
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_before = Pt(10)
    p.paragraph_format.space_after = Pt(3)
    p.paragraph_format.line_spacing = 1.15
    p.paragraph_format.first_line_indent = Mm(0)
    p.paragraph_format.keep_with_next = True
    r = p.add_run(text)
    set_run_font(r, size=12, bold=True, color=BLACK)
    return p


def add_code_block(doc, title, code_text):
    p_lbl = add_p(doc, title, size=10, bold=True, italic=True, align=WD_ALIGN_PARAGRAPH.LEFT,
                  space_before=8, space_after=2, first_indent_mm=0, color=GRAY, keep_with_next=True)
    tbl = doc.add_table(rows=1, cols=1)
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    cell = tbl.cell(0, 0)
    cell.width = Mm(148)
    set_cell_shading(cell, LIGHT_HEX)
    set_cell_margins(cell, top=80, bottom=80, left=130, right=100)
    tcPr = cell._tc.get_or_add_tcPr()
    borders = parse_xml(
        f'<w:tcBorders {nsdecls("w")}>'
        f'<w:top w:val="single" w:sz="4" w:color="{BORDER_HEX}"/>'
        f'<w:bottom w:val="single" w:sz="4" w:color="{BORDER_HEX}"/>'
        f'<w:left w:val="single" w:sz="18" w:color="{BLUE_HEX}"/>'
        f'<w:right w:val="single" w:sz="4" w:color="{BORDER_HEX}"/>'
        f'</w:tcBorders>'
    )
    tcPr.append(borders)
    p = cell.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.line_spacing = 1.05
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.first_line_indent = Mm(0)
    r = p.add_run(code_text.strip())
    set_run_font(r, name="Consolas", size=7.8, color=RGBColor(0x0F, 0x17, 0x2A))
    add_p(doc, "", size=4, space_after=4, first_indent_mm=0)


def add_table_styled(doc, number, caption, headers, rows, font_size=9.5, col_widths=None):
    # Caption ABOVE table (Guideline Section 3.10 & 5.3)
    cap = add_p(doc, f"{number}: {caption}", size=11, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
                line_spacing=1.15, space_before=10, space_after=4, first_indent_mm=0, keep_with_next=True)
    tbl = doc.add_table(rows=1 + len(rows), cols=len(headers))
    tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    tbl.autofit = True
    set_table_borders(tbl)

    # Header row repeat
    hdr_row = tbl.rows[0]
    trPr = hdr_row._tr.get_or_add_trPr()
    trPr.append(OxmlElement("w:tblHeader"))
    trPr.append(OxmlElement("w:cantSplit"))
    for j, h in enumerate(headers):
        cell = hdr_row.cells[j]
        set_cell_shading(cell, NAVY_HEX)
        set_cell_margins(cell, top=65, bottom=65, left=80, right=80)
        cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
        p = cell.paragraphs[0]
        p.alignment = WD_ALIGN_PARAGRAPH.LEFT
        p.paragraph_format.line_spacing = 1.05
        p.paragraph_format.space_after = Pt(0)
        p.paragraph_format.first_line_indent = Mm(0)
        p.paragraph_format.keep_with_next = True
        r = p.add_run(str(h))
        set_run_font(r, size=font_size, bold=True, color=RGBColor(0xFF, 0xFF, 0xFF))

    for i, row_data in enumerate(rows):
        row = tbl.rows[i + 1]
        row._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))
        bg = ALT_HEX if i % 2 == 1 else "FFFFFF"
        for j, val in enumerate(row_data):
            cell = row.cells[j]
            set_cell_shading(cell, bg)
            set_cell_margins(cell, top=50, bottom=50, left=80, right=80)
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            p = cell.paragraphs[0]
            p.alignment = WD_ALIGN_PARAGRAPH.LEFT
            p.paragraph_format.line_spacing = 1.08
            p.paragraph_format.space_after = Pt(0)
            p.paragraph_format.first_line_indent = Mm(0)
            r = p.add_run(str(val))
            set_run_font(r, size=font_size, bold=(j == 0 and len(str(val)) <= 12))

    if col_widths:
        for row in tbl.rows:
            for j, w in enumerate(col_widths):
                row.cells[j].width = Mm(w)

    add_p(doc, "", size=4, space_after=6, first_indent_mm=0)
    return tbl


def add_figure(doc, fig_num, caption, path, width_mm=144):
    p_img = doc.add_paragraph()
    p_img.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p_img.paragraph_format.space_before = Pt(10)
    p_img.paragraph_format.space_after = Pt(4)
    p_img.paragraph_format.first_line_indent = Mm(0)
    p_img.paragraph_format.keep_with_next = True
    if os.path.exists(path):
        p_img.add_run().add_picture(path, width=Mm(width_mm))
    else:
        # Clean bordered placeholder (NEVER fake screenshots!)
        tbl = doc.add_table(rows=1, cols=1)
        tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
        tbl.rows[0]._tr.get_or_add_trPr().append(OxmlElement("w:cantSplit"))
        cell = tbl.cell(0, 0)
        cell.width = Mm(142)
        set_cell_shading(cell, ALT_HEX)
        set_cell_margins(cell, top=220, bottom=220, left=140, right=140)
        set_table_borders(tbl, color="94A3B8", sz="6")
        cp = cell.paragraphs[0]
        cp.alignment = WD_ALIGN_PARAGRAPH.CENTER
        cp.paragraph_format.line_spacing = 1.2
        cp.paragraph_format.keep_with_next = True
        r = cp.add_run(f"[LIVE SCREENSHOT PENDING CAPTURE]\n{fig_num}: {caption}\n\nEnable Chrome Remote Debugging & log in to Salesforce NewOrg.\nPersonal emails and sensitive data will be redacted before final PDF.")
        set_run_font(r, size=9.5, italic=True, color=GRAY)
    # Caption BELOW figure
    add_p(doc, f"{fig_num}: {caption}", size=11, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          line_spacing=1.15, space_before=2, space_after=10, first_indent_mm=0)


def read_snippet(rel_path, start_line, end_line):
    fp = os.path.join(SKILLORA_SRC, rel_path)
    if not os.path.exists(fp):
        return f"// Source file not found: {rel_path}"
    with open(fp, "r", encoding="utf-8") as f:
        lines = f.readlines()
    return "".join(lines[start_line - 1:end_line])


def build():
    doc = Document()

    # Configure base Normal & Heading styles (TNR)
    normal = doc.styles["Normal"]
    normal.font.name = "Times New Roman"
    normal.font.size = Pt(12)
    for hname, hsz in [("Heading 1", 16), ("Heading 2", 12), ("Heading 3", 12)]:
        st = doc.styles[hname]
        st.font.name = "Times New Roman"
        st.font.size = Pt(hsz)
        st.font.bold = True
        st.font.color.rgb = NAVY

    # =========================================================
    # SECTION 1: COVER / TITLE PAGE (counted as i, unprinted)
    # =========================================================
    sec1 = doc.sections[0]
    configure_section(sec1, footer_fmt="lowerRoman", start=1, suppress_first_footer=True)

    p = add_p(doc, D.PROJECT_TITLE, size=18, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
              line_spacing=1.15, space_before=18, space_after=14, first_indent_mm=0, color=NAVY)
    add_p(doc, "A Project Report Submitted\nin Partial Fulfillment of the Requirements\nfor the Degree of",
          size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, line_spacing=1.2, space_before=4, space_after=10, first_indent_mm=0)
    add_p(doc, D.DEGREE, size=18, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          line_spacing=1.15, space_before=4, space_after=6, first_indent_mm=0)
    add_p(doc, "in", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=2, space_after=2, first_indent_mm=0)
    add_p(doc, D.SPECIALIZATION, size=16, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=0, space_after=14, first_indent_mm=0)
    add_p(doc, "by", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=0, space_after=6, first_indent_mm=0)

    # Students table (clean centered layout, no borders)
    st_tbl = doc.add_table(rows=len(D.STUDENTS), cols=2)
    st_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    remove_table_borders(st_tbl)
    for i, (sname, sroll) in enumerate(D.STUDENTS):
        c0, c1 = st_tbl.rows[i].cells[0], st_tbl.rows[i].cells[1]
        c0.width = Mm(70); c1.width = Mm(60)
        p0 = c0.paragraphs[0]; p0.alignment = WD_ALIGN_PARAGRAPH.RIGHT; p0.paragraph_format.space_after = Pt(3)
        set_run_font(p0.add_run(sname), size=14, bold=True)
        p1 = c1.paragraphs[0]; p1.alignment = WD_ALIGN_PARAGRAPH.LEFT; p1.paragraph_format.space_after = Pt(3)
        set_run_font(p1.add_run(f"  (Roll No. {sroll})"), size=12, bold=True)

    add_p(doc, "Under the Supervision of", size=12, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=16, space_after=6, first_indent_mm=0)
    sup_tbl = doc.add_table(rows=1, cols=2)
    sup_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    remove_table_borders(sup_tbl)
    for j, (sup_name, sup_desig) in enumerate(D.SUPERVISORS):
        c = sup_tbl.rows[0].cells[j]
        c.width = Mm(72)
        cp = c.paragraphs[0]; cp.alignment = WD_ALIGN_PARAGRAPH.CENTER; cp.paragraph_format.line_spacing = 1.15
        set_run_font(cp.add_run(f"{sup_name}\n"), size=13, bold=True)
        set_run_font(cp.add_run(f"{sup_desig}\n{D.DEPARTMENT}"), size=11, bold=False)

    # 30 mm Logo placeholder (highlighted blank — no official KIET logo file found!)
    add_p(doc, "", size=6, space_after=10, first_indent_mm=0)
    logo_tbl = doc.add_table(rows=1, cols=1)
    logo_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    lc = logo_tbl.cell(0, 0)
    lc.width = Mm(30)
    set_cell_shading(lc, WARN_BG)
    set_cell_margins(lc, top=220, bottom=220, left=40, right=40)
    set_table_borders(logo_tbl, color="D97706", sz="8")
    lp = lc.paragraphs[0]; lp.alignment = WD_ALIGN_PARAGRAPH.CENTER; lp.paragraph_format.line_spacing = 1.0
    set_run_font(lp.add_run("[INSERT KIET\nLOGO — 30 mm]"), size=7.5, bold=True, color=RGBColor(0x92, 0x40, 0x0E))

    add_p(doc, "to the", size=12, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=14, space_after=2, first_indent_mm=0)
    add_p(doc, D.FACULTY, size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=0, space_after=6, first_indent_mm=0)
    add_p(doc, D.INSTITUTE.upper(), size=15, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=2, space_after=4, first_indent_mm=0, color=NAVY)
    add_p(doc, f"Academic Session: {D.SESSION}", size=12, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=2, space_after=8, first_indent_mm=0)
    add_p(doc, D.SUBMISSION_MONTH, size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=2, space_after=0, first_indent_mm=0)

    # =========================================================
    # SECTION 2: PRELIMINARY PAGES (ii, iii, ... lowercase Roman)
    # =========================================================
    sec2 = doc.add_section(WD_SECTION.NEW_PAGE)
    configure_section(sec2, footer_fmt="lowerRoman", start=2, suppress_first_footer=False)

    # --- DECLARATION (double spacing, heading 70 mm from top -> 25+45 mm) ---
    p_dec = add_p(doc, "DECLARATION", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
                  space_before=0, space_after=14, first_indent_mm=0)
    p_dec.paragraph_format.space_before = Mm(45)
    for r in p_dec.runs:
        r.underline = True

    dec_text = (
        f"We hereby declare that the work presented in this project report entitled "
        f"\"{D.PROJECT_TITLE_CASE}\", was carried out by us in partial fulfillment of the "
        f"requirements for the award of the degree of Master of Computer Applications (MCA) "
        f"from {D.INSTITUTE}. We have not submitted the matter embodied in this report for "
        f"the award of any other degree or diploma of any other University or Institute."
    )
    add_p(doc, dec_text, size=12, line_spacing=2.0, space_after=6, first_indent_mm=0)
    add_p(doc, "We have given due credit to the original authors and sources for all the words, ideas, diagrams, graphics, computer programs, experiments, and results that are not our original contribution. We affirm that no portion of our work is plagiarized, and that all reported experiments, deployment identifiers, Apex test runs, and results accurately reflect our actual implementation.",
          size=12, line_spacing=2.0, space_after=12, first_indent_mm=0)

    sig_tbl = doc.add_table(rows=len(D.STUDENTS), cols=3)
    sig_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    remove_table_borders(sig_tbl)
    for i, (sname, sroll) in enumerate(D.STUDENTS):
        cells = sig_tbl.rows[i].cells
        cells[0].width = Mm(58); cells[1].width = Mm(58); cells[2].width = Mm(34)
        p0 = cells[0].paragraphs[0]; set_run_font(p0.add_run(f"Name: {sname}"), size=11, bold=True)
        p1 = cells[1].paragraphs[0]; set_run_font(p1.add_run(f"Roll No.: {sroll}"), size=11)
        p2 = cells[2].paragraphs[0]; p2.alignment = WD_ALIGN_PARAGRAPH.RIGHT; set_run_font(p2.add_run("(Signature)"), size=11, italic=True)
        for c in cells:
            c.paragraphs[0].paragraph_format.space_after = Pt(8)

    add_p(doc, f"Program: Master of Computer Applications (MCA)\nDate: ___________________\nPlace: Ghaziabad",
          size=11, line_spacing=1.35, align=WD_ALIGN_PARAGRAPH.LEFT, space_before=6, space_after=0, first_indent_mm=0)

    # --- CERTIFICATE (double spacing, heading 70 mm from top) ---
    doc.add_page_break()
    p_cert = add_p(doc, "CERTIFICATE", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
                   space_before=0, space_after=18, first_indent_mm=0)
    p_cert.paragraph_format.space_before = Mm(45)
    for r in p_cert.runs:
        r.underline = True

    names_str = "Shreyans Sharma (Roll No. 202510116100208), Shubham Awasthi (Roll No. 202510116100210), and Shashank Chaturvedi (Roll No. 202510116100200)"
    cert_text = (
        f"Certified that {names_str} have carried out the project work presented in this "
        f"report entitled \"{D.PROJECT_TITLE_CASE}\" for the award of Master of Computer "
        f"Applications (MCA) from {D.INSTITUTE} under our supervision during the academic "
        f"session {D.SESSION}. The report embodies results of original work carried out by "
        f"the students themselves, and the contents of this report do not form the basis for "
        f"the award of any other degree to the candidates or to anybody else from this or "
        f"any other University/Institution."
    )
    add_p(doc, cert_text, size=12, line_spacing=2.0, space_after=40, first_indent_mm=0)

    c_tbl = doc.add_table(rows=1, cols=2)
    c_tbl.alignment = WD_TABLE_ALIGNMENT.CENTER
    remove_table_borders(c_tbl)
    for j, (sup_name, sup_desig) in enumerate(D.SUPERVISORS):
        c = c_tbl.rows[0].cells[j]
        c.width = Mm(73)
        cp = c.paragraphs[0]; cp.alignment = WD_ALIGN_PARAGRAPH.CENTER; cp.paragraph_format.line_spacing = 1.4
        set_run_font(cp.add_run("_________________________\n"), size=11)
        set_run_font(cp.add_run("Signature\n\n"), size=11, italic=True)
        set_run_font(cp.add_run(f"{sup_name}\n"), size=12, bold=True)
        set_run_font(cp.add_run(f"{sup_desig}\n{D.DEPARTMENT}\n{D.INSTITUTE}"), size=10.5)

    add_p(doc, "Place: Ghaziabad\nDate: ___________________", size=11, line_spacing=1.5,
          align=WD_ALIGN_PARAGRAPH.LEFT, space_before=36, first_indent_mm=0)

    # --- ABSTRACT (single spacing, max 4 pages, no cross citations) ---
    doc.add_page_break()
    add_p(doc, D.PROJECT_TITLE_CASE, size=13, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          line_spacing=1.15, space_before=12, space_after=4, first_indent_mm=0)
    add_p(doc, "Shreyans Sharma, Shubham Awasthi, Shashank Chaturvedi", size=11, bold=True,
          align=WD_ALIGN_PARAGRAPH.CENTER, line_spacing=1.15, space_after=10, first_indent_mm=0)
    p_abs = add_p(doc, "ABSTRACT", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
                  space_before=4, space_after=12, first_indent_mm=0)
    for ap in D.ABSTRACT_PARAGRAPHS:
        add_p(doc, ap, size=12, line_spacing=1.0, space_after=8, first_indent_mm=10)

    # --- ACKNOWLEDGEMENT (single spacing, max 1 page) ---
    doc.add_page_break()
    add_p(doc, "ACKNOWLEDGEMENTS", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=12, space_after=16, first_indent_mm=0)
    for ak in D.ACKNOWLEDGEMENT_PARAGRAPHS:
        add_p(doc, ak, size=12, line_spacing=1.0, space_after=10, first_indent_mm=10)
    add_p(doc, "\n\nShreyans Sharma (202510116100208)\nShubham Awasthi (202510116100210)\nShashank Chaturvedi (202510116100200)",
          size=11, bold=True, align=WD_ALIGN_PARAGRAPH.RIGHT, line_spacing=1.35, space_before=24, first_indent_mm=0)

    # --- TABLE OF CONTENTS (1.5 spacing, Word auto-field!) ---
    doc.add_page_break()
    add_p(doc, "TABLE OF CONTENTS", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=8, space_after=14, first_indent_mm=0)
    p_toc = doc.add_paragraph()
    p_toc.paragraph_format.line_spacing = 1.5
    p_toc.paragraph_format.first_line_indent = Mm(0)
    add_field(p_toc, 'TOC \\o "1-3" \\h \\z \\u', size=11)
    add_p(doc, "(Note: Per guideline PDF p. 7, Title Page, Certificate, and Acknowledgements are accounted for in Roman numbering but omitted from the Table of Contents entries.)",
          size=9, italic=True, color=GRAY, space_before=10, first_indent_mm=0)

    # --- LIST OF TABLES (single spacing) ---
    doc.add_page_break()
    add_p(doc, "LIST OF TABLES", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=8, space_after=12, first_indent_mm=0)
    all_lot = [
        ("Table 2.1", "Comparative Analysis of Existing Project Allocation Approaches vs. Skillora"),
        ("Table 3.1", "Functional Requirements Matrix (FR-01 to FR-15)"),
        ("Table 3.2", "Non-Functional Requirements Specification (NFR-01 to NFR-08)"),
        ("Table 3.3", "Hardware Requirements"),
        ("Table 3.4", "Software and Platform Requirements"),
        ("Table 3.5", "User Roles and Responsibility Matrix"),
        ("Table 3.6", "Core Use Case Specifications (UC-01 to UC-08)"),
        ("Table 4.1", "Skillora Custom Object Relationship Summary"),
        ("Table 4.2", "Skill Proficiency Scoring Weights in SkilloraMatchingController"),
        ("Table 5.1", "Formula and Cross-Object Formula Fields in Skillora (8 Fields)"),
        ("Table 5.2", "Active Validation Rules in Skillora (11 Rules)"),
        ("Table 5.3", "Skillora Email Templates and Triggering Events (7 Classic Templates)"),
        ("Table 5.4", "Organization-Wide Defaults and Sharing Configuration"),
        ("Table 5.5", "Skillora Permission Sets and Object Access Matrix"),
        ("Table 5.6", "Reports and Executive Dashboard Inventory"),
        ("Table 6.1", "Apex Test Suite Execution Summary (Verified from NewOrg)"),
        ("Table 6.2", "FCFS Allocation Test Cases and Results"),
        ("Table 6.3", "Skill Matching Test Cases and Results"),
        ("Table 6.4", "Team, Team Member, Availability, and Task Test Cases"),
        ("Table 6.5", "Email Notification & Duplicate Prevention Test Cases"),
        ("Table 6.6", "Live End-to-End Verification Logs (E2E_PROOF_20261225_* in NewOrg)"),
        ("Table 6.7", "Verified Salesforce Deployment History (NewOrg)"),
        ("Table 6.8", "Live Apex Code Coverage by Component (ApexCodeCoverageAggregate)"),
        ("Tables I.1–I.10", "Custom Object Field Dictionaries (10 Skillora Objects, Appendix I)"),
        ("Table II.1", "Skillora Apex Class Inventory (22 Classes, Appendix II)"),
        ("Table III.1", "Skillora Apex Trigger Inventory (5 Triggers, Appendix III)"),
        ("Table IV.1", "Skillora Lightning Web Component Inventory (5 LWCs, Appendix IV)"),
    ]
    lot_tbl = doc.add_table(rows=len(all_lot), cols=2)
    remove_table_borders(lot_tbl)
    for i, (num, cap) in enumerate(all_lot):
        c0, c1 = lot_tbl.rows[i].cells[0], lot_tbl.rows[i].cells[1]
        c0.width = Mm(32); c1.width = Mm(118)
        p0 = c0.paragraphs[0]; p0.paragraph_format.line_spacing = 1.0; p0.paragraph_format.space_after = Pt(4)
        set_run_font(p0.add_run(num), size=11, bold=True)
        p1 = c1.paragraphs[0]; p1.paragraph_format.line_spacing = 1.0; p1.paragraph_format.space_after = Pt(4)
        set_run_font(p1.add_run(cap), size=11)

    # --- LIST OF FIGURES (single spacing) ---
    doc.add_page_break()
    add_p(doc, "LIST OF FIGURES", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=8, space_after=12, first_indent_mm=0)
    all_lof = [
        ("Fig. 4.1", "Skillora Multi-Layer Salesforce Architecture"),
        ("Fig. 4.2", "Data Flow Diagram – Level 0 (Context Diagram)"),
        ("Fig. 4.3", "Data Flow Diagram – Level 1 (Core Skillora Processes)"),
        ("Fig. 4.4", "Data Flow Diagram – Level 2 (FCFS Allocation & Notification Pipeline)"),
        ("Fig. 4.5", "Skillora Entity Relationship Diagram (10 Custom Objects)"),
        ("Fig. 4.6", "Skillora Use Case Diagram"),
        ("Fig. 4.7", "End-to-End Skillora Activity Diagram"),
        ("Fig. 4.8", "Sequence Diagram: Project Open, Late Skill Trigger, FCFS & Team Allocation"),
        ("Fig. 4.9", "Skill Matching Algorithm Flowchart"),
        ("Fig. 4.10", "FCFS Allocation & Record-Locking Flowchart"),
        ("Fig. 4.11", "Automated Email Notification & Deduplication Workflow"),
        ("Fig. 4.12", "Developer Availability & Scheduled Deadline Workflow"),
        ("Fig. 6.1", "Skillora Apex Code Coverage by Component"),
    ] + [(fn, fc) for fn, fc, _ in D.SCREENSHOT_SLOTS]

    lof_tbl = doc.add_table(rows=len(all_lof), cols=2)
    remove_table_borders(lof_tbl)
    for i, (num, cap) in enumerate(all_lof):
        c0, c1 = lof_tbl.rows[i].cells[0], lof_tbl.rows[i].cells[1]
        c0.width = Mm(26); c1.width = Mm(124)
        p0 = c0.paragraphs[0]; p0.paragraph_format.line_spacing = 1.0; p0.paragraph_format.space_after = Pt(4)
        set_run_font(p0.add_run(num), size=11, bold=True)
        p1 = c1.paragraphs[0]; p1.paragraph_format.line_spacing = 1.0; p1.paragraph_format.space_after = Pt(4)
        set_run_font(p1.add_run(cap), size=11)

    # --- LIST OF ABBREVIATIONS (single spacing) ---
    doc.add_page_break()
    add_p(doc, "LIST OF ABBREVIATIONS", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=8, space_after=12, first_indent_mm=0)
    ab_tbl = doc.add_table(rows=len(D.ABBREVIATIONS), cols=2)
    remove_table_borders(ab_tbl)
    for i, (abbr, full) in enumerate(D.ABBREVIATIONS):
        c0, c1 = ab_tbl.rows[i].cells[0], ab_tbl.rows[i].cells[1]
        c0.width = Mm(30); c1.width = Mm(120)
        p0 = c0.paragraphs[0]; p0.paragraph_format.line_spacing = 1.0; p0.paragraph_format.space_after = Pt(3)
        set_run_font(p0.add_run(abbr), size=11, bold=True)
        p1 = c1.paragraphs[0]; p1.paragraph_format.line_spacing = 1.0; p1.paragraph_format.space_after = Pt(3)
        set_run_font(p1.add_run(full), size=11)

    # =========================================================
    # SECTION 3: MAIN BODY — ARABIC PAGE NUMBERS FROM 1
    # =========================================================
    sec3 = doc.add_section(WD_SECTION.NEW_PAGE)
    configure_section(sec3, footer_fmt="decimal", start=1, suppress_first_footer=False)

    # ---------------------- CHAPTER 1 ------------------------
    add_chapter_heading(doc, 1, "INTRODUCTION", first_in_section=True)
    add_h2(doc, "1.1 Background")
    add_p(doc, "Modern software delivery depends on assembling the right mix of engineering talent rapidly, fairly, and transparently. Across IT enterprises, academic incubation centres, and multi-project software teams, managers routinely coordinate dozens of developers possessing varying technical stacks, proficiency tiers, years of experience, certifications, and project commitments. When team formation relies on disconnected spreadsheets, chat threads, and manual email follow-ups, staffing decisions become slow, subjective, and difficult to audit.")
    add_p(doc, "Skillora: Intelligent Developer Project Management and Team Allocation System was conceived to replace manual developer-to-project coordination with a unified, automated, cloud-hosted platform built natively on Salesforce CRM. Every workflow—from developer onboarding and unique ID generation to skill-based recommendation, First-Come, First-Served (FCFS) allocation, automatic team formation, availability restoration, task execution, and email notification auditing—runs inside a single transactional multi-tenant system.")

    add_h2(doc, "1.2 Introduction to Salesforce CRM and Lightning Platform")
    add_p(doc, "Salesforce is a leading cloud Platform-as-a-Service (PaaS) and Software-as-a-Service (SaaS) ecosystem enabling organizations to design relational custom data models, enforce enterprise security, automate business processes declaratively via Flow Builder and Validation Rules, and implement complex transactional logic using Apex [3]. User interfaces are built using Lightning Web Components (LWC), a standards-based framework grounded in HTML5, ES6+ JavaScript, and the Salesforce Lightning Design System (SLDS) [7], [10]. Salesforce enforces strict governor limits per transaction to guarantee equitable performance across tenants [6].")

    add_h2(doc, "1.3 Problem Statement")
    add_p(doc, "Traditional developer allocation processes suffer from six recurring operational deficiencies: (i) absence of standardized unique developer identifiers across spreadsheets and tools; (ii) unstructured tracking of technical skills, proficiency levels, and certifications; (iii) subjective or biased selection of applicants instead of deterministic, timestamp-ordered allocation; (iv) race conditions allowing concurrent acceptances to exceed project team capacity or double-book developers onto overlapping projects; (v) stale availability states when projects pass deadlines; and (vi) missing or duplicated email notifications with no centralized audit trail.")

    add_h2(doc, "1.4 Motivation")
    add_p(doc, "The motivation behind Skillora is to demonstrate how cloud-native enterprise architecture can transform an error-prone human workflow into a verifiable, fair, auditable, and governor-limit-safe software platform. Combining weighted skill eligibility with strict FCFS priority balances technical suitability against transparent queue fairness—ensuring qualified developers who apply earliest receive guaranteed consideration without manual favouritism or accidental over-allocation.")

    add_h2(doc, "1.5 Project Objectives")
    for lead, body in [
        ("Standardized Developer Registry:", "Auto-generate unique Developer IDs (DEV-0001, DEV-0002, ...) and default Active/Available profile states."),
        ("Structured Skill Taxonomy:", "Model Developer_Skill__c and Project_Skill__c with proficiency, minimum experience, weights, and certification flags."),
        ("Intelligent Skill Matching:", "Rank active developers in descending order of weighted match score while excluding ineligible candidates."),
        ("Transaction-Safe FCFS Allocation:", "Process applications by Submission_Timestamp__c using SOQL FOR UPDATE row locking to protect capacity."),
        ("Automated Team & Task Lifecycle:", "Auto-create/reuse Team__c and Team_Member__c records and provide full CRUD Project Task management."),
        ("Automated Availability & Email Engine:", "Track ongoing assignments via daily Scheduled/Batch Apex and log all notifications in Email_Log__c with persistent deduplication."),
        ("Enterprise Security & Analytics:", "Implement Roles, Permission Sets, OWDs, Sharing Rules, 6 Reports, and an Executive Dashboard."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "1.6 Project Scope")
    add_p(doc, "Skillora encompasses ten custom objects, twenty-two Apex classes (runtime, utility, test factory, and test suites), five Apex triggers, five custom Lightning Web Components, one active Record-Triggered Flow, seven Classic Email Templates, three roles, three permission sets, two sharing rules, six reports, one executive dashboard, and one scheduled Apex job deployed in Salesforce Developer Edition (NewOrg, Org ID: 00Dhg000000skFdEAI). External items explicitly outside scope include paid SMS gateways, third-party SMTP relays (which would overcome the Developer Edition 15-emails-per-day cap), and external Experience Cloud customer logins.")

    add_h2(doc, "1.7 Proposed Solution – Skillora")
    add_p(doc, "Skillora integrates declarative metadata and programmatic Apex behind a modern five-module LWC experience: Dashboard (Skillora_Home), Projects & 7-Tab Workspace (Skillora_Projects), Teams (Skillora_Teams), Team Members (Skillora_Team_Members), and Project Tasks (Skillora_Project_Tasks), alongside standard tabs for Developers, Applications, Skills, Reports, and Email Logs. Whenever projects open or skills are updated on either Project_Skill__c or Developer_Skill__c, eligible developers are notified automatically without duplicate emails.")

    add_h2(doc, "1.8 Advantages")
    for lead, body in [
        ("Eliminates Over-Allocation:", "Sorted Project__c row locking via FOR UPDATE guarantees team size never exceeds Team_Size__c."),
        ("Transparent Fairness:", "Timestamp-ordered FCFS eliminates manual bias among qualified applicants."),
        ("Full Auditability:", "Every email dispatch, failure, or skip is captured in Email_Log__c with explicit status and error messages."),
        ("Zero Duplicate Alerts:", "In-memory and persistent Email_Log__c checks prevent duplicate alerts across multi-step UI saves."),
        ("Unified SaaS Experience:", "Consistent SLDS-aligned LWCs connect Portfolio, Matching, FCFS, Team, Roster, and Task views."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "1.9 Limitations")
    add_p(doc, "Skillora currently runs inside a Salesforce Developer Edition organization, which restricts outbound external SingleEmail messages to 15 per 24-hour period and has no Org-Wide Email Address or custom DKIM domain configured. Additionally, Project_Task__c does not contain a Description__c field in existing metadata, two duplicate active Skill__c records named Java exist in historical data, and the standalone utility class SkilloraProjectTaskSeeder has 0% automated test coverage.")

    add_h2(doc, "1.10 Organisation of the Report")
    add_p(doc, "The remainder of this report is organized as follows: Chapter 2 surveys existing developer management approaches and compares them with Skillora. Chapter 3 specifies functional, non-functional, hardware, and software requirements alongside feasibility and use case analyses. Chapter 4 presents architectural, DFD, ERD, UML, and algorithmic designs. Chapter 5 details the actual Apex, Trigger, Flow, security, LWC, and analytics implementation with source excerpts. Chapter 6 documents verified Apex test runs, live end-to-end execution logs, deployments, coverage, and live screenshots. Chapter 7 concludes with achievements, limitations, and future scope, followed by References and Appendices I–VIII.")

    # ---------------------- CHAPTER 2 ------------------------
    add_chapter_heading(doc, 2, "LITERATURE REVIEW")
    add_h2(doc, "2.1 Existing Developer Management Systems")
    add_p(doc, "Software teams traditionally manage talent pools through human-resource spreadsheets, generic CRM contact lists, or collaboration platforms such as issue trackers and shared drives. Standard software engineering texts emphasize structured resource planning, traceability, and automated feedback loops to minimize scheduling friction and defect rework [1], [14]. However, general-purpose tools seldom model multi-dimensional skill proficiency alongside real-time project assignment constraints.")

    add_h2(doc, "2.2 Traditional Project Allocation Systems")
    add_p(doc, "Conventional allocation workflows rely on one of three patterns: (a) manager-driven manual assignment based on familiarity; (b) broadcast announcements inviting email replies; or (c) ticket-based self-claim boards. Without formal eligibility validation, skill-weight scoring, or atomic capacity locking, these patterns frequently produce mismatched teams, unfair selection order, missed availability conflicts, and duplicated roster records.")

    add_h2(doc, "2.3 Salesforce Platform Overview")
    add_p(doc, "Salesforce provides an integrated cloud stack combining relational custom objects, declarative validation rules, cross-object formulas, Flow automation, strongly typed server-side Apex [3], event-driven Triggers [5], SOQL database queries [13], row-level locking via FOR UPDATE [8], asynchronous Batch and Schedulable Apex [2], [4], outbound Messaging APIs [9], and multi-layered security covering OWDs, roles, permission sets, and field-level security [11], [12]. Building Skillora directly on Salesforce inherits ACID database transactions, managed hosting, audit logging, and native reporting without maintaining separate infrastructure.")

    add_h2(doc, "2.4 Analysis of Existing System")
    add_p(doc, "Prior to Skillora’s engineering upgrades, preliminary manual workflows and early project iterations exhibited several structural gaps: project notifications ran only when Project__c was inserted as Open (missing Project_Skill__c records added afterward), developer skill updates did not notify newly eligible candidates for existing open projects, deduplication relied solely on static memory sets, validation rule Task_Completion_Check erroneously compared Percent values against 100 instead of 1.0, and standalone Team, Team Member, and Task LWC views were absent.")

    add_h2(doc, "2.5 Limitations of Existing System")
    for lead, body in [
        ("Execution-Order Blind Spots:", "Child skill records inserted after parent Open projects missed initial notification queries."),
        ("Static Availability Data:", "Developers remained marked Unavailable after deadlines passed unless manually reset."),
        ("No Persistent Notification Audit:", "Without Email_Log__c, administrators could not inspect failures such as daily quota limits."),
        ("Fragmented Navigation:", "Users had to jump across raw object tabs without a unified Project Workspace."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "2.6 Proposed Skillora System")
    add_p(doc, "Skillora resolves these limitations through cohesive event-driven architecture: triggers on Developer__c, Developer_Skill__c, Project__c, Project_Skill__c, and Application__c cooperate through reusable handler and service classes. Persistent Email_Log__c deduplication ensures idempotent notifications across separate transactions; FOR UPDATE locking enforces strict FCFS capacity safety; daily Batch Apex reconciles developer availability; and five cohesive LWC pages unify Portfolio, Matching, FCFS, Team, Member, and Task workflows.")

    add_h2(doc, "2.7 Comparative Analysis")
    for num, cap, hdrs, rws in TABLES_CH2:
        add_table_styled(doc, num, cap, hdrs, rws, font_size=9.2, col_widths=[36, 36, 36, 42])

    # ---------------------- CHAPTER 3 ------------------------
    add_chapter_heading(doc, 3, "SYSTEM ANALYSIS AND REQUIREMENTS")
    add_h2(doc, "3.1 Functional Requirements")
    add_p(doc, "Requirements were elicited around the complete developer-to-project lifecycle, preserving all existing Skillora objects and business contracts while eliminating identified gaps. Table 3.1 maps each functional requirement directly to its implemented Salesforce artifact.")
    add_table_styled(doc, *TABLES_CH3[0], font_size=8.8, col_widths=[16, 78, 56])

    add_h2(doc, "3.2 Non-Functional Requirements")
    add_p(doc, "Non-functional constraints ensure enterprise reliability inside Salesforce’s multi-tenant execution environment [6]. Table 3.2 summarizes all eight core non-functional requirements.")
    add_table_styled(doc, *TABLES_CH3[1], font_size=8.8, col_widths=[18, 40, 92])

    add_h2(doc, "3.3 Hardware Requirements")
    add_table_styled(doc, *TABLES_CH3[2], font_size=9.2, col_widths=[34, 62, 54])

    add_h2(doc, "3.4 Software Requirements")
    add_table_styled(doc, *TABLES_CH3[3], font_size=9.0, col_widths=[34, 58, 58])

    add_h2(doc, "3.5 Feasibility Study")
    add_h3(doc, "3.5.1 Technical Feasibility")
    add_p(doc, "All required capabilities—relational schemas, row-level locking, scheduled batch jobs, outbound templated email, role-based security, and responsive web interfaces—are natively supported by the Salesforce Lightning Platform. Verification on NewOrg confirmed clean deployment (189/189 baseline components and 19/19 integration components) with zero compilation or governor-limit violations.")
    add_h3(doc, "3.5.2 Operational Feasibility")
    add_p(doc, "Skillora adopts familiar SLDS patterns, searchable card and table layouts, inline modals, confirmation dialogs, and automated notifications. Administrators and project managers require minimal training because every module resides inside a single Skillora Lightning App navigation bar.")
    add_h3(doc, "3.5.3 Economic Feasibility")
    add_p(doc, "Development, testing, and academic demonstration incurred zero licensing cost by utilizing Salesforce Developer Edition, Visual Studio Code, Salesforce CLI, and open-source Python tooling. Production deployment costs scale predictably with Salesforce licensing and eliminate custom server hosting, OS patching, and database administration overhead.")

    add_h2(doc, "3.6 User Requirements and Role Matrix")
    add_table_styled(doc, *TABLES_CH3[4], font_size=9.0, col_widths=[32, 46, 72])

    add_h2(doc, "3.7 Use Case Descriptions")
    add_table_styled(doc, *TABLES_CH3[5], font_size=8.8, col_widths=[16, 38, 32, 64])

    # ---------------------- CHAPTER 4 ------------------------
    add_chapter_heading(doc, 4, "SYSTEM DESIGN")
    add_h2(doc, "4.1 System Architecture")
    add_p(doc, "Skillora follows a strict five-layer cloud architecture (Fig. 4.1) separating Presentation (LWCs), Controller APIs (@AuraEnabled with sharing Apex), Business Logic & Automation (Triggers, Handlers, Services, Batch, Scheduler, Flow), Data Persistence & Security (10 Custom Objects, Roles, PermSets, OWDs, Sharing Rules), and External Messaging & Analytics (Classic Email Templates, Reports, Dashboard, Cron).")
    add_figure(doc, "Fig. 4.1", "Skillora Multi-Layer Salesforce Architecture", os.path.join(DIAG_DIR, "fig_4_1_architecture.png"))

    add_h2(doc, "4.2 Data Flow Diagrams")
    add_p(doc, "Data flow decomposition progresses from the high-level context boundary (Fig. 4.2), through core functional processes and data stores (Fig. 4.3), to the detailed FCFS allocation and deduplicated notification pipeline (Fig. 4.4).")
    add_figure(doc, "Fig. 4.2", "Data Flow Diagram – Level 0 (Context Diagram)", os.path.join(DIAG_DIR, "fig_4_2_dfd_level0.png"), width_mm=138)
    add_figure(doc, "Fig. 4.3", "Data Flow Diagram – Level 1 (Core Skillora Processes)", os.path.join(DIAG_DIR, "fig_4_3_dfd_level1.png"))
    add_figure(doc, "Fig. 4.4", "Data Flow Diagram – Level 2 (FCFS Allocation & Notification Pipeline)", os.path.join(DIAG_DIR, "fig_4_4_dfd_level2.png"))

    add_h2(doc, "4.3 Entity Relationship Diagram and Salesforce Object Model")
    add_p(doc, "Skillora persists data across ten custom objects rather than duplicating standard CRM entities. Fig. 4.5 illustrates Master-Detail ownership (solid bold arrows) and Lookup references (dashed arrows). Notice that Email_Log__c intentionally uses a text Related_Record_Id__c field so a single audit object can log Developer, Project, Application, and Team events uniformly without creating four separate lookup columns.")
    add_figure(doc, "Fig. 4.5", "Skillora Entity Relationship Diagram (10 Custom Objects)", os.path.join(DIAG_DIR, "fig_4_5_erd.png"), width_mm=146)

    add_h2(doc, "4.4 Database Design")
    add_p(doc, "Table 4.1 consolidates all thirteen custom object relationships verified directly from Salesforce metadata XML. Detailed field-level dictionaries (all 79 custom fields) are provided in Appendix I (Tables I.1–I.10).")
    add_table_styled(doc, *TABLES_CH4[0], font_size=8.6, col_widths=[30, 32, 26, 28, 34])

    add_h2(doc, "4.5 Behavioural Diagrams")
    add_h3(doc, "4.5.1 Use Case Diagram")
    add_figure(doc, "Fig. 4.6", "Skillora Use Case Diagram", os.path.join(DIAG_DIR, "fig_4_6_use_case.png"), width_mm=140)
    add_h3(doc, "4.5.2 Activity Diagram")
    add_figure(doc, "Fig. 4.7", "End-to-End Skillora Activity Diagram", os.path.join(DIAG_DIR, "fig_4_7_activity.png"), width_mm=140)
    add_h3(doc, "4.5.3 Sequence Diagram")
    add_p(doc, "Fig. 4.8 traces the complete cross-transaction runtime sequence verified live in NewOrg—including initial project creation with zero skills, subsequent skill insertion triggering notifications without duplicating the admin alert, and FCFS allocation creating the Team and Team Member records.")
    add_figure(doc, "Fig. 4.8", "Sequence Diagram: Project Open, Late Skill Trigger, FCFS & Team Allocation", os.path.join(DIAG_DIR, "fig_4_8_sequence.png"), width_mm=146)

    add_h2(doc, "4.6 Algorithmic Workflows")
    add_h3(doc, "4.6.1 Skill Matching Flowchart and Scoring Model")
    add_p(doc, "SkilloraMatchingController computes a deterministic percentage score between 0.00 and 100.00 for every Active developer across each requested project. If a developer matches at least one required skill (matchedSkills > 0), the weighted score is computed as:")
    add_p(doc, "MatchScore = min(100, ( Sum(w_i × s_i) / Sum(w_i) ) × 100 + B_avail)        (Eq. 4.1)",
          size=11, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER, space_before=6, space_after=6, first_indent_mm=0)
    add_p(doc, "where w_i is the project skill weight (defaulting to 1 if null or non-positive), s_i is the adjusted proficiency ratio (Table 4.2), and B_avail equals 5 only when matchedSkills > 0 and Availability__c = 'Available'. Zero-skill developers strictly score 0.00 and never receive the +5 availability bonus. Fig. 4.9 depicts the algorithm.")
    add_table_styled(doc, *TABLES_CH4[1], font_size=8.6, col_widths=[40, 18, 30, 26, 36])
    add_figure(doc, "Fig. 4.9", "Skill Matching Algorithm Flowchart", os.path.join(DIAG_DIR, "fig_4_9_skill_matching.png"), width_mm=138)

    add_h3(doc, "4.6.2 FCFS Allocation Flowchart and Record Locking")
    add_p(doc, "Skill matching establishes eligibility, while FCFS determines allocation priority strictly by Submission_Timestamp__c (tie-broken by CreatedDate and record Id). Before evaluating capacity, SkilloraProjectAllocationHandler sorts Project__c IDs and executes SELECT ... FOR UPDATE [8] to prevent deadlocks and concurrent over-allocation (Fig. 4.10).")
    add_figure(doc, "Fig. 4.10", "FCFS Allocation & Record-Locking Flowchart", os.path.join(DIAG_DIR, "fig_4_10_fcfs.png"), width_mm=138)

    add_h3(doc, "4.6.3 Email Notification Workflow")
    add_figure(doc, "Fig. 4.11", "Automated Email Notification & Deduplication Workflow", os.path.join(DIAG_DIR, "fig_4_11_email_workflow.png"), width_mm=144)

    add_h3(doc, "4.6.4 Developer Availability and Scheduled Deadline Workflow")
    add_figure(doc, "Fig. 4.12", "Developer Availability & Scheduled Deadline Workflow", os.path.join(DIAG_DIR, "fig_4_12_availability.png"), width_mm=142)

    # ---------------------- CHAPTER 5 ------------------------
    add_chapter_heading(doc, 5, "IMPLEMENTATION")
    add_h2(doc, "5.1 Developer Management and Unique Developer ID Generation")
    add_p(doc, "Every developer record in Developer__c receives a unique, immutable identifier through an AutoNumber field (Developer_ID__c) formatted as DEV-{0000}. On insertion, DeveloperTrigger delegates to SkilloraDeveloperTriggerHandler.handleBeforeInsert to default blank Profile_Status__c to 'Active', blank Availability__c to 'Available', and trim Email__c whitespace. In after insert, handleAfterInsert queues both the Developer Welcome email (using Developer__c.Email__c) and an Admin notification to sshreyans75@gmail.com.")

    add_h2(doc, "5.2 Developer Skills and Late-Skill Notification")
    add_p(doc, "Developer_Skill__c links Developer__c (Master-Detail) to Skill__c (Lookup) while capturing Experience_Level__c, Years_of_Experience__c, and Certified__c. A key enhancement implemented during development is DeveloperSkillTrigger (after insert, after update). Whenever a developer acquires a new skill or upgrades proficiency/experience/certification, the trigger queries all Open projects requiring that Skill__c ID and invokes SkilloraProjectEmailHandler.sendProjectNotifications—ensuring late-eligible developers still receive project notifications without duplicating prior alerts.")

    add_h2(doc, "5.3 Project Management and Project Skills")
    add_p(doc, "Project__c stores project scope (Name, Description__c, Category__c), staffing parameters (Team_Size__c, Start_Date__c, Deadline__c, Budget__c, Priority__c, Status__c), and optional Assigned_Developer__c. Because both the standard New Project form and SkilloraProjectController.createProject save Project__c before Project_Skill__c child records exist, ProjectSkillTrigger (after insert, after update) complements ProjectTrigger by re-evaluating matching developers once required skills are added or changed.")

    add_h2(doc, "5.4 Skill Matching Algorithm")
    add_p(doc, "SkilloraMatchingController exposes getMatches(Id projectId) for LWC consumption and getMatchesByProject(Set<Id> projectIds) for bulk trigger execution. A single SOQL query per object loads Project_Skill__c, Active Developer__c, ongoing assignments via SkilloraAvailabilityService, and matching Developer_Skill__c rows. Results are sorted via MatchComparator by matchScore DESC, rating DESC, and yearsOfExperience DESC.")

    add_h2(doc, "5.5 Application Management and FCFS Allocation Engine")
    add_p(doc, "SkilloraApplicationController creates timestamped Pending applications (Submission_Timestamp__c = System.now()) and blocks duplicate active submissions for the same Developer+Project pair. ApplicationTrigger invokes SkilloraProjectAllocationHandler, which locks parent Project__c records in sorted ID order using FOR UPDATE, orders pending applications strictly by Submission_Timestamp__c ASC, CreatedDate ASC, Id ASC, checks capacity before claiming/assigning, verifies Active + Available + no ongoing project + skill match, and marks each application Accepted or Rejected with an explicit Rejection_Reason__c.")

    add_h2(doc, "5.6 Automatic Team and Team Member Management")
    add_p(doc, "When applications are accepted, SkilloraApplicationHandler.createTeamMembers creates or reuses exactly one Team__c per project, checks active member counts against Project__c.Team_Size__c under row lock, prevents duplicate Team_Member__c records, assigns 'Team Lead' to the first member and 'Backend Developer' to subsequent members, transitions the team to 'Active' when capacity fills, marks developers Unavailable, and dispatches Team Allocation emails. SkilloraTeamController extends this with getAllTeams(), getAllTeamMembers(), getActiveDevelopers(), and updateTeamStatus(), powering the dedicated Teams and Team Members pages.")

    add_h2(doc, "5.7 Project Task Management")
    add_p(doc, "SkilloraTaskController provides getProjectTasks(Id), getAllTasks(), createTask(), editTask(), updateTask(), and deleteTask(). Status and Priority values are validated against restricted picklists, dates satisfy Due_Date__c >= Start_Date__c, and Completion__c values between 0 and 100 in Apex automatically map to Percent validation rules (0.0–1.0). The active Flow Project_Task_Auto_Complete complements Apex updates when completion reaches 100%. Note: Project_Task__c metadata contains no Description__c field; accordingly, the UI notes this transparently instead of inventing a custom field.")

    add_h2(doc, "5.8 Developer Availability Automation")
    add_p(doc, "SkilloraAvailabilityService defines a project as ongoing when Status__c is neither 'Completed' nor 'Cancelled' AND (Deadline__c is null OR Deadline__c >= TODAY). Developers are marked Unavailable immediately upon allocation and are restored to Available only when zero ongoing projects remain—handling multi-project overlaps safely. SkilloraAvailabilityScheduler is scheduled live in NewOrg as 'Skillora Daily Availability Refresh' (WAITING, next fire 2026-12-25T19:00:00Z / 00:30 IST), launching SkilloraAvailabilityBatch nightly.")

    add_h2(doc, "5.9 Email Notification System")
    add_p(doc, "All outbound mail routes through SkilloraEmailNotification.sendBulk() using a unified EmailRequest abstraction, lazy-loaded Classic EmailTemplates, regex email validation via System.Pattern.matches (explicitly namespace-qualified because an unrelated org class named pattern.cls shadows System.Pattern), governor-limit checks, allOrNothing=false sends, and Email_Log__c audit persistence. Persistent cross-transaction deduplication in SkilloraProjectEmailHandler queries existing Email_Log__c records where Status__c = 'Sent', ensuring failed sends (Status__c = 'Failed') remain retryable. Table 5.3 lists all seven templates.")
    add_table_styled(doc, *TABLES_CH5[1], font_size=8.6, col_widths=[45, 39, 32, 34])

    add_h2(doc, "5.10 Declarative Metadata: Formulas and Validation Rules")
    add_p(doc, "Skillora defines eight formula and cross-object formula fields (Table 5.1) and eleven active validation rules (Table 5.2, extracted directly from repository XML). Notably, Task_Completion_Check was corrected during Phase 2 auditing from Completion__c > 100 to Completion__c > 1 because Salesforce evaluates Percent fields as 0.0–1.0 inside formula contexts.")
    add_table_styled(doc, *TABLES_CH5[0], font_size=8.6, col_widths=[26, 40, 26, 58])
    vr_rows = [[v["object"], v["name"], v["active"], v["message"]] for v in META["validation_rules"]]
    add_table_styled(doc, "Table 5.2", "Active Validation Rules in Skillora (11 Rules)",
                     ["Object", "Rule Name", "Active", "Error Message"], vr_rows, font_size=8.1, col_widths=[28, 48, 12, 62])

    add_h2(doc, "5.11 Security Implementation")
    add_p(doc, "Security follows defense-in-depth across three roles (Skillora_Director → Skillora_Project_Manager → Skillora_Developer), three permission sets, Organization-Wide Defaults, two sharing rules, with sharing Apex controllers, and object/field-level permissions [11], [12].")
    add_table_styled(doc, *TABLES_CH5[2], font_size=8.6, col_widths=[34, 30, 30, 56])
    add_table_styled(doc, *TABLES_CH5[3], font_size=8.8, col_widths=[38, 56, 56])

    add_h2(doc, "5.12 Page Layouts, Quick Actions, App Navigation, and Tabs")
    add_p(doc, "Nine Skillora object layouts were enriched with formula and audit fields (e.g., Submission_Timestamp__c and Rejection_Reason__c on Application Layout; Is_Overdue__c and Days_Remaining__c on Project Layout). Two Quick Actions—Project__c.New_Project_Task and Project__c.Mark_Project_Completed—streamline record-page operations. Skillora.app-meta.xml exposes twelve navigation tabs: Dashboard, Developers, Projects, Applications, Teams, Team Members, Project Tasks, Skills, Developer Skills, Project Skills, Reports (standard-report), and Email Logs.")

    add_h2(doc, "5.13 Lightning Web Components")
    for lead, body in [
        ("skilloraDashboard (Skillora_Home):", "Hero banner with live availability rate, 8 KPI cards, Project & Application status bars, Top Demanded Skills, Quick Actions, Recent Projects, Recent Applications, Team Allocation Overview, and Available Developers cards."),
        ("skilloraProjectList (Skillora_Projects):", "Searchable/sortable Card & Table directory with KPI quick filters, Create Project modal, and a unified 7-tab Project Workspace (Overview, Required Skills, Skill Matching, Applications, Team, Team Members, Project Tasks with full Task CRUD & delete confirmation)."),
        ("skilloraTeamList (Skillora_Teams):", "Displays all Team__c records with capacity fill bars, status update selector, and full roster modal linking Team → Project → Team Members → Developer."),
        ("skilloraTeamMemberList (Skillora_Team_Members):", "Directory of all Team_Member__c records with Developer Name, ID, Email, Team, Project, Role, Match Score, Joined Date, Status, search/filters, and Remove confirmation modal."),
        ("skilloraTaskList (Skillora_Project_Tasks):", "Cross-project Task CRUD hub with Create/Edit modals, Delete confirmation, Quick Complete, progress bars, and Project/Status/Priority filters."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "5.14 Reports and Executive Dashboard")
    add_table_styled(doc, *TABLES_CH5[4], font_size=8.6, col_widths=[56, 20, 74])

    add_h2(doc, "5.15 Representative Apex Implementation Listings")
    add_code_block(doc, "Listing 5.1: DeveloperSkillTrigger.trigger (Late-Skill Notification Trigger)",
                   read_snippet("triggers/DeveloperSkillTrigger.trigger", 1, 50))
    add_code_block(doc, "Listing 5.2: Persistent Cross-Transaction Deduplication (SkilloraProjectEmailHandler.cls, lines 50–80)",
                   read_snippet("classes/SkilloraProjectEmailHandler.cls", 50, 80))

    # ---------------------- CHAPTER 6 ------------------------
    add_chapter_heading(doc, 6, "TESTING AND RESULTS")
    add_h2(doc, "6.1 Testing Methodology")
    add_p(doc, "Verification combined four tiers: (i) isolated Apex unit and integration tests using SkilloraTestDataFactory with SeeAllData=false; (ii) declarative validation rule boundary checks (0%, 50%, 100%, negative, >100%); (iii) bulk governor-limit and concurrency stress tests; and (iv) a controlled live end-to-end execution on NewOrg using isolated E2E_PROOF_20261225_* records without touching historical data.")

    add_h2(doc, "6.2 Automated Apex Test Suite")
    add_p(doc, "Table 6.1 records both the earlier 16/16 baseline test run and the current 22/22 verified suite executed directly on NewOrg.")
    add_table_styled(doc, *TABLES_CH6[0], font_size=8.8, col_widths=[34, 28, 28, 16, 12, 10, 22])

    add_h2(doc, "6.3 Functional Test Case Results")
    add_table_styled(doc, *TABLES_CH6[1], font_size=8.5, col_widths=[20, 44, 40, 34, 12])
    add_table_styled(doc, *TABLES_CH6[2], font_size=8.5, col_widths=[20, 44, 40, 34, 12])
    add_table_styled(doc, *TABLES_CH6[3], font_size=8.5, col_widths=[20, 44, 40, 34, 12])
    add_table_styled(doc, *TABLES_CH6[4], font_size=8.3, col_widths=[20, 40, 38, 34, 18])

    add_h2(doc, "6.4 Controlled Live End-to-End Proof (NewOrg)")
    add_p(doc, "On 2026-12-25 (01:20–01:22 IST), a three-transaction live verification created isolated records E2E_PROOF_20261225_Skill (a0Ihg000000CqvhEAC), E2E_PROOF_20261225_DevA (DEV-0093, a0Jhg000000Bhb7EAC), E2E_PROOF_20261225_Project (a0Lhg000003b3I9EAI), and Project_Skill__c (a0Mhg000000AIRtEAO). Transaction 2 inserted Developer_Skill__c (a0Khg000000SaN7EAK) after project creation, firing DeveloperSkillTrigger and queueing EL-00135 with full description, required skills, 100.00% match score, and apply instructions—without duplicating EL-00134. Transaction 3 submitted APP-0077 (Accepted), auto-created Team a0Ohg000003tvdREAQ and TM-0054, set DEV-0093 to Unavailable, and verified Task create, edit (60% In Progress), complete (100%), and delete (0 remaining). Table 6.6 lists all eight resulting Email_Log__c records (personal email masked).")
    add_table_styled(doc, *TABLES_CH6[5], font_size=8.5, col_widths=[20, 44, 34, 16, 36])

    add_h2(doc, "6.5 Deployment History and Verification")
    add_table_styled(doc, *TABLES_CH6[6], font_size=8.5, col_widths=[34, 26, 20, 12, 58])

    add_h2(doc, "6.6 Code Coverage Analysis")
    add_p(doc, "Live ApexCodeCoverageAggregate data confirms 19 of 20 Skillora classes and triggers exceed Salesforce’s 75% deployment threshold (75.9% to 100.0%). Two honest disclosures apply: (a) the standalone utility class SkilloraProjectTaskSeeder is 0/97 covered (0.0%), and (b) org-wide coverage across the shared Developer Edition org stands at 72%, pulled down by unrelated pre-existing Trailhead/practice classes outside Skillora.")
    add_table_styled(doc, *TABLES_CH6[7], font_size=8.5, col_widths=[64, 28, 30, 28])
    add_figure(doc, "Fig. 6.1", "Skillora Apex Code Coverage by Component (Live ApexCodeCoverageAggregate)", os.path.join(DIAG_DIR, "fig_6_1_coverage.png"), width_mm=144)

    add_h2(doc, "6.7 Email Delivery Verification Boundary")
    add_p(doc, "In strict adherence to testing honesty, this report separates Salesforce-side acceptance from external SMTP delivery. Email_Log__c.Status__c = 'Sent' and debug EMAIL_QUEUE events prove that Messaging.sendEmail() succeeded and Salesforce accepted the message for relay. External Gmail inbox receipt cannot be independently verified via CLI and is therefore explicitly marked 'Not Executed (CLI)' in Table 6.5 (TC-EM-07). During earlier testing on 2026-12-23, Developer Edition’s 15-emails-per-day cap triggered SINGLE_EMAIL_LIMIT_EXCEEDED on EL-00117 through EL-00129; all failures were caught cleanly without rolling back user transactions.")

    add_h2(doc, "6.8 Live Application Screenshots (NewOrg, Redacted)")
    add_p(doc, "Figures 6.2 through 6.16 present all fifteen actual live Salesforce Lightning screenshots captured from NewOrg (1440×900) with every visible personal email address redacted cleanly (Figs. 6.4 and 6.12). Zero records were created, modified, or deleted during capture.",
          size=12, line_spacing=1.15, space_after=6, first_indent_mm=10)
    for fig_num, cap, fn in D.SCREENSHOT_SLOTS:
        add_figure(doc, fig_num, cap, os.path.join(SHOT_DIR, fn), width_mm=142)

    # ---------------------- CHAPTER 7 ------------------------
    add_chapter_heading(doc, 7, "CONCLUSION AND FUTURE SCOPE")
    add_h2(doc, "7.1 Project Summary")
    add_p(doc, "Skillora demonstrates a complete, cloud-native developer project management and team allocation platform engineered on Salesforce CRM. Across ten custom objects, twenty-two Apex classes, five event-driven triggers, five custom Lightning Web Components, one active Flow, seven email templates, six reports, one executive dashboard, and scheduled batch automation, the platform digitizes the end-to-end staffing lifecycle with strong transactional integrity and auditability.")

    add_h2(doc, "7.2 Key Achievements")
    for lead, body in [
        ("Reliable End-to-End Notifications:", "Added both ProjectSkillTrigger and DeveloperSkillTrigger with persistent Email_Log__c deduplication and enriched email templates."),
        ("Concurrency-Safe FCFS Allocation:", "Protected team capacities using sorted SOQL FOR UPDATE locking and deterministic Timestamp ordering."),
        ("Cohesive Multi-Module Workspace:", "Unified Dashboard, Projects (7-tab Workspace), Teams, Team Members, Project Tasks, Reports, and Email Logs inside the Skillora Lightning App."),
        ("High Automated Test Quality:", "Verified 22/22 passing Apex tests with 75.9%–100% coverage on all 19 runtime Skillora classes/triggers plus a live E2E proof on NewOrg."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "7.3 Organizational Benefits")
    add_p(doc, "Organizations adopting Skillora gain faster project staffing, auditable and unbiased FCFS candidate selection, automated availability hygiene across overlapping assignments, centralized email troubleshooting, and real-time portfolio visibility without maintaining dedicated web or database servers.")

    add_h2(doc, "7.4 Known Limitations and Operational Disclosures")
    for lead, body in [
        ("Developer Edition Email Quota:", "Outbound SingleEmail is capped at 15 external messages per 24 hours; production Enterprise/Unlimited orgs remove this bottleneck."),
        ("No Org-Wide Email Address / DKIM:", "Self-sent @gmail.com notifications without domain verification risk Spam classification by external providers."),
        ("Duplicate Java Skill__c Entries:", "Two active Java records exist in historical org data; merging or enforcing a unique external key is recommended before production."),
        ("Missing Task Description Field:", "Project_Task__c currently omits Description__c metadata; existing fields were preserved without inventing unrequested schema."),
        ("Utility Seeder Coverage:", "SkilloraProjectTaskSeeder remains at 0% coverage (outside runtime app flows)."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "7.5 Future Enhancements")
    for lead, body in [
        ("Experience Cloud Self-Service Portal:", "Expose dedicated external developer logins for browsing open projects and submitting applications."),
        ("Verified Custom Email Domain:", "Configure Org-Wide Email Addresses with SPF/DKIM/DMARC records and move to high-throughput transactional relay."),
        ("Unique Skill Enforcement:", "Add case-insensitive deduplication and migrate historical duplicate Java Skill__c records."),
        ("Task Description & Dependencies:", "Add Description__c, attachments, and subtask dependencies to Project_Task__c."),
        ("AI-Assisted Match Tuning:", "Incorporate historical project delivery ratings and velocity into adaptive matching weights."),
    ]:
        add_bullet(doc, lead, body)

    add_h2(doc, "7.6 Final Conclusion")
    add_p(doc, "Skillora successfully fulfills its academic and engineering objectives by delivering a technically sound, governor-limit-safe, security-hardened, and thoroughly verified Salesforce application ready for MCA evaluation and demonstration. By combining declarative Salesforce strengths with disciplined Apex engineering and honest operational disclosures, the system provides a scalable blueprint for intelligent software team allocation.")

    # ---------------------- REFERENCES -----------------------
    doc.add_page_break()
    add_p(doc, "REFERENCES", size=14, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER,
          space_before=14, space_after=18, first_indent_mm=0, color=NAVY)
    for idx, ref in enumerate(D.REFERENCES, 1):
        p = doc.add_paragraph()
        p.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY
        p.paragraph_format.line_spacing = 1.0
        p.paragraph_format.left_indent = Mm(9)
        p.paragraph_format.first_line_indent = Mm(-9)
        p.paragraph_format.space_after = Pt(6)
        r = p.add_run(f"[{idx}]  {ref}")
        set_run_font(r, size=11)

    # ---------------------- APPENDICES -----------------------
    # APPENDIX I: All 10 Custom Object Field Dictionaries (exact from XML)
    add_appendix_heading(doc, "I", "CUSTOM OBJECT AND FIELD DICTIONARY")
    add_p(doc, "Tables I.1 through I.10 list all 79 custom fields extracted directly from SkilloraProject Salesforce metadata XML files.",
          size=11, first_indent_mm=0, space_after=6)
    objs = ["Project__c", "Application__c", "Developer__c", "Team__c", "Team_Member__c",
            "Project_Task__c", "Project_Skill__c", "Developer_Skill__c", "Skill__c", "Email_Log__c"]
    for idx, obj in enumerate(objs, 1):
        frows = []
        for fld in META["objects"][obj]:
            detail = fld["referenceTo"] or fld["displayFormat"] or (
                f"Formula" if fld["formula"] else (f"len={fld['length']}" if fld["length"] else "")
            )
            frows.append([fld["api"], fld["label"], fld["type"], fld["required"] or "false", detail])
        add_table_styled(doc, f"Table I.{idx}", f"Field Dictionary – {obj}",
                         ["API Name", "Label", "Type", "Req.", "Ref / Format / Notes"],
                         frows, font_size=8.0, col_widths=[40, 32, 24, 12, 42])

    # APPENDIX II: Apex Classes
    add_appendix_heading(doc, "II", "APEX CLASS INVENTORY")
    apex_rows = [
        ["SkilloraApplicationController", "Runtime API", "Project applications, FCFS read API, status update"],
        ["SkilloraApplicationHandler", "Handler", "Auto Team__c & Team_Member__c, Unavailable, Team emails"],
        ["SkilloraAvailabilityBatch", "Batch Apex", "Nightly bulk developer availability reconciliation"],
        ["SkilloraAvailabilityScheduler", "Schedulable", "Cron launcher (00:30 IST / 19:00 UTC)"],
        ["SkilloraAvailabilityService", "Service", "Ongoing project detection & availability refresh"],
        ["SkilloraDashboardController", "Runtime API", "Real-time KPIs, breakdowns, skills & recent lists"],
        ["SkilloraDeveloperTriggerHandler", "Handler", "Defaults (Active/Available) & welcome/admin emails"],
        ["SkilloraEmailNotification", "Service", "Unified sendBulk, templates, regex check, Email_Log__c"],
        ["SkilloraMatchingController", "Runtime API", "Weighted matching, eligibility & MatchComparator"],
        ["SkilloraProjectAllocationHandler", "Handler", "FCFS ordering, FOR UPDATE lock, accept/reject"],
        ["SkilloraProjectController", "Runtime API", "Project CRUD & skill read API"],
        ["SkilloraProjectEmailHandler", "Handler", "Bulk open/complete notices & persistent dedup"],
        ["SkilloraProjectTaskSeeder", "Utility", "Sample task seeder (0% coverage; non-runtime)"],
        ["SkilloraTaskController", "Runtime API", "Task getAll/getProject, create, edit, update, delete"],
        ["SkilloraTeamController", "Runtime API", "Team & Member directories, status, add/remove"],
        ["SkilloraTestDataFactory", "@IsTest", "Shared test data builders & static state reset"],
        ["SkilloraAllocationTest", "@IsTest", "5 FCFS, capacity, dup & team creation tests"],
        ["SkilloraAvailabilitySchedulerTest", "@IsTest", "3 deadline, multi-project & cron tests"],
        ["SkilloraControllersTest", "@IsTest", "3 controller, VR, Team/Member & Task CRUD tests"],
        ["SkilloraDeveloperTriggerTest", "@IsTest", "2 registration defaults, DEV-ID & blank email tests"],
        ["SkilloraEmailNotificationTest", "@IsTest", "7 email, late-skill, dedup & exclusion tests"],
        ["SkilloraMatchingControllerTest", "@IsTest", "2 matching score, sort & eligibility tests"],
    ]
    add_table_styled(doc, "Table II.1", "Skillora Apex Class Inventory (22 Classes)",
                     ["Class Name", "Role", "Primary Responsibility"],
                     apex_rows, font_size=8.2, col_widths=[52, 24, 74])

    # APPENDIX III: Triggers
    add_appendix_heading(doc, "III", "APEX TRIGGER INVENTORY")
    trig_rows = [
        ["ApplicationTrigger", "Application__c", "before/after insert, after update", "SkilloraProjectAllocationHandler / ApplicationHandler"],
        ["DeveloperTrigger", "Developer__c", "before insert, after insert", "SkilloraDeveloperTriggerHandler"],
        ["DeveloperSkillTrigger", "Developer_Skill__c", "after insert, after update", "SkilloraProjectEmailHandler (Open projects)"],
        ["ProjectTrigger", "Project__c", "after insert, after update", "EmailHandler + AvailabilityService"],
        ["ProjectSkillTrigger", "Project_Skill__c", "after insert, after update", "SkilloraProjectEmailHandler"],
    ]
    add_table_styled(doc, "Table III.1", "Skillora Apex Trigger Inventory (5 Triggers)",
                     ["Trigger Name", "Object", "Events", "Delegated Handler / Service"],
                     trig_rows, font_size=8.6, col_widths=[36, 30, 38, 46])

    # APPENDIX IV: LWC Components
    add_appendix_heading(doc, "IV", "LIGHTNING WEB COMPONENT INVENTORY")
    lwc_rows = [
        ["skilloraDashboard", "Skillora_Home", "SkilloraDashboardController.getDashboardData"],
        ["skilloraProjectList", "Skillora_Projects", "Project, Matching, Application, Team & Task Controllers"],
        ["skilloraTeamList", "Skillora_Teams", "SkilloraTeamController (getAllTeams, updateTeamStatus)"],
        ["skilloraTeamMemberList", "Skillora_Team_Members", "SkilloraTeamController (getAllTeamMembers, removeMember)"],
        ["skilloraTaskList", "Skillora_Project_Tasks", "SkilloraTaskController + Project & Team options"],
    ]
    add_table_styled(doc, "Table IV.1", "Skillora Lightning Web Component Inventory (5 LWCs)",
                     ["Component Name", "FlexiPage / Tab", "Connected Apex Controllers"],
                     lwc_rows, font_size=8.6, col_widths=[40, 42, 68])

    # APPENDIX V: Key SOQL Queries
    add_appendix_heading(doc, "V", "IMPORTANT SOQL QUERIES")
    add_code_block(doc, "Query V.1: Deadlock-Safe Project Locking (SkilloraProjectAllocationHandler)",
                   "SELECT Id, Name, Team_Size__c, Status__c, Deadline__c\nFROM Project__c\nWHERE Id IN :sortedProjectIds\nFOR UPDATE")
    add_code_block(doc, "Query V.2: Persistent Cross-Transaction Email Deduplication (SkilloraProjectEmailHandler)",
                   "SELECT Email_Type__c, Related_Record_Id__c, Recipient__c\nFROM Email_Log__c\nWHERE Related_Record_Id__c IN :projectIdStrings\nAND Email_Type__c IN ('Project Notification', 'Admin - Project Open')\nAND Status__c = 'Sent'\nAND Recipient__c != null")
    add_code_block(doc, "Query V.3: Strict FCFS Ordering (SkilloraApplicationController)",
                   "SELECT Id, Name, Project__c, Developer__r.Name, Submission_Timestamp__c,\n       Status__c, Match_Score__c, Rejection_Reason__c\nFROM Application__c\nWHERE Project__c = :projectId\nORDER BY Submission_Timestamp__c ASC NULLS LAST, CreatedDate ASC, Id ASC")
    add_code_block(doc, "Query V.4: Ongoing Project Detection (SkilloraAvailabilityService)",
                   "SELECT Developer__c, Team__r.Project__c\nFROM Team_Member__c\nWHERE Developer__c IN :developerIds\nAND Status__c IN ('Active', 'Invited')\nAND Team__r.Project__c != null\nAND Team__r.Project__r.Status__c NOT IN ('Completed', 'Cancelled')\nAND (Team__r.Project__r.Deadline__c = null OR Team__r.Project__r.Deadline__c >= :today)")

    # APPENDIX VI: Test Results Summary
    add_appendix_heading(doc, "VI", "EXTENDED TEST EXECUTION SUMMARY")
    add_p(doc, "Full verified test run 707hg00000Dg7AUAAZ executed on 2026-12-24T19:33:09Z–19:33:23Z UTC across NewOrg: 22 methods executed, 22 passed, 0 failed, 0 skipped. Prior baseline run 707hg00000DYvQ7AAL (2026-12-23T16:18:51Z) passed 16/16 methods.",
          size=11, first_indent_mm=0, space_after=8)
    add_table_styled(doc, "Table VI.1", "Test Class Distribution (Current Suite: 707hg00000Dg7AUAAZ)",
                     ["Apex Test Class", "Methods", "Passed", "Failed"],
                     [
                         ["SkilloraEmailNotificationTest", "7", "7", "0"],
                         ["SkilloraAllocationTest", "5", "5", "0"],
                         ["SkilloraAvailabilitySchedulerTest", "3", "3", "0"],
                         ["SkilloraControllersTest", "3", "3", "0"],
                         ["SkilloraDeveloperTriggerTest", "2", "2", "0"],
                         ["SkilloraMatchingControllerTest", "2", "2", "0"],
                         ["TOTAL", "22", "22", "0"],
                     ], font_size=9.2, col_widths=[72, 26, 26, 26])

    # APPENDIX VII: Deployment Summary
    add_appendix_heading(doc, "VII", "DEPLOYMENT SUMMARY LOG")
    add_p(doc, "All six deployments to target org NewOrg (00Dhg000000skFdEAI) completed with Status = Succeeded and zero component errors. Three classes referenced by the active scheduled cron job (SkilloraAvailabilityScheduler, SkilloraAvailabilityBatch, SkilloraAvailabilityService) were excluded from incremental updates to avoid Salesforce cron-lock conflicts.",
          size=11, first_indent_mm=0, space_after=8)
    add_table_styled(doc, "Table VII.1", "Complete Verified Deployments (NewOrg)",
                     ["Deploy ID", "Timestamp (UTC)", "Deployed", "Errors", "Scope"],
                     D.TABLES_CH6[6][3], font_size=8.5, col_widths=[34, 26, 18, 12, 60])

    # APPENDIX VIII: Screenshot Capture Checklist
    add_appendix_heading(doc, "VIII", "LIVE SCREENSHOT CAPTURE STATUS")
    shot_rows = []
    for fnum, cap, fn in D.SCREENSHOT_SLOTS:
        exists = os.path.exists(os.path.join(SHOT_DIR, fn))
        shot_rows.append([fnum, cap, fn, "Captured" if exists else "Pending Login"])
    add_table_styled(doc, "Table VIII.1", "Status of Required Live Salesforce Screenshots (15 Screens)",
                     ["Figure", "Screen / Module", "Expected File", "Status"],
                     shot_rows, font_size=8.4, col_widths=[18, 62, 44, 26])

    os.makedirs(OUT_DIR, exist_ok=True)
    doc.save(DOCX_OUT)
    print("DOCX SAVED:", DOCX_OUT)


def update_toc_and_export_pdf():
    import win32com.client
    word = win32com.client.DispatchEx("Word.Application")
    word.Visible = False
    word.DisplayAlerts = 0
    try:
        wdoc = word.Documents.Open(DOCX_OUT)
        # Update all fields including automatic TOC with real page numbers!
        wdoc.Fields.Update()
        for toc in wdoc.TablesOfContents:
            toc.Update()
        wdoc.Save()
        wdoc.SaveAs(PDF_OUT, FileFormat=17)  # wdFormatPDF = 17
        pages = wdoc.ComputeStatistics(2)  # wdStatisticPages
        print(f"PDF EXPORTED: {PDF_OUT} | Total Pages: {pages}")
        wdoc.Close(False)
    finally:
        word.Quit()


if __name__ == "__main__":
    build()
    if "--pdf" in sys.argv:
        update_toc_and_export_pdf()
