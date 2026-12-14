#!/usr/bin/env python3
"""Genera docs/datapath.svg: el datapath del procesador uniciclo.

Uso:
    python tools/datapath_svg.py            # escribe docs/datapath.svg

Cada bloque y cada señal corresponde a una instancia o net de
src/riscv_single_cycle.sv. Al cambiar el datapath (por ejemplo al agregar
RV32M) se edita la sección DIAGRAMA y se vuelve a generar.
"""

import os

W, H = 1320, 940
OY = 85                      # desplazamiento vertical del diagrama (deja sitio al título)
out = []


def p(x, y):
    return f"{x},{y + OY}"


# ---------------------------------------------------------------- primitivas
def wire(pts, kind="d", arrow=True, width=None):
    cls = "wd" if kind == "d" else "wc"
    mk = f' marker-end="url(#a{kind})"' if arrow else ""
    sw = f' stroke-width="{width}"' if width else ""
    out.append(f'<polyline class="{cls}"{sw} points="{" ".join(p(x, y) for x, y in pts)}"{mk}/>')


def dot(x, y, kind="d"):
    out.append(f'<circle class="dot{kind}" cx="{x}" cy="{y + OY}" r="3.4"/>')


def text(x, y, s, cls="lbl", anchor="start"):
    out.append(f'<text class="{cls}" x="{x}" y="{y + OY}" text-anchor="{anchor}">{s}</text>')


def block(x0, y0, x1, y1, title, inst=None, new=False, title_dy=0):
    out.append(f'<rect class="{"bnew" if new else "blk"}" x="{x0}" y="{y0 + OY}" '
               f'width="{x1 - x0}" height="{y1 - y0}" rx="6"/>')
    lines = title.split("\n")
    cy = (y0 + y1) / 2 + title_dy - (len(lines) - 1) * 8 - (6 if inst else 0)
    for i, ln in enumerate(lines):
        text((x0 + x1) / 2, cy + 5 + i * 16, ln, "ttl", "middle")
    if inst:
        text((x0 + x1) / 2, cy + 5 + len(lines) * 16, inst, "inst", "middle")


def clock(x, y):
    out.append(f'<polyline class="clk" points="{p(x - 7, y)} {p(x, y - 9)} {p(x + 7, y)}"/>')


def mux(x0, y0, x1, y1, labels, new=False):
    """Trapecio: lado izquierdo (entradas) alto, derecho (salida) más corto."""
    k = 14
    out.append(f'<polygon class="{"bnew" if new else "blk"}" points="{p(x0, y0)} {p(x1, y0 + k)} '
               f'{p(x1, y1 - k)} {p(x0, y1)}"/>')
    for y, s in labels:
        text(x0 + 4, y + 4, s, "port")


def adder(x0, y0, x1, y1):
    out.append(f'<rect class="blk" x="{x0}" y="{y0 + OY}" width="{x1 - x0}" height="{y1 - y0}" rx="6"/>')
    text((x0 + x1) / 2, (y0 + y1) / 2 + 7, "+", "plus", "middle")


def and_gate(x, y, w=34, h=40):
    r = h / 2
    out.append(f'<path class="gate" d="M{p(x, y)} H{x + w - r} A{r},{r} 0 0 1 {p(x + w - r, y + h)} '
               f'H{x} Z"/>')


def or_gate(x, y, w=40, h=40):
    out.append(f'<path class="gate" d="M{p(x, y)} Q{p(x + w * 0.65, y)} {p(x + w, y + h / 2)} '
               f'Q{p(x + w * 0.65, y + h)} {p(x, y + h)} Q{p(x + w * 0.3, y + h / 2)} {p(x, y)} Z"/>')


# ---------------------------------------------------------------- DIAGRAMA
def diagrama():
    # --- MUX del siguiente PC ---
    mux(45, 320, 75, 460, [(345, "00"), (390, "01"), (435, "10")], new=True)
    text(60, 478, "u_mux_pc", "inst", "middle")
    wire([(75, 390), (120, 390)])
    text(97, 383, "PCNext", "lbl", "middle")

    # --- PC ---
    block(120, 350, 190, 430, "PC", "u_pc", new=True)
    clock(155, 430)
    text(138, 322, "reset", "clbl", "middle")
    wire([(138, 328), (138, 350)], "c")

    # --- PC -> IMEM, +4, PCTarget ---
    wire([(190, 390), (235, 390)])
    text(198, 383, "PC", "lbl")
    dot(215, 390)
    wire([(215, 390), (215, 625), (880, 625)])
    dot(215, 485)
    wire([(215, 485), (250, 485)])

    # --- Memoria de instrucciones ---
    block(235, 330, 350, 450, "Instruction\nMemory", "u_imem")
    text(240, 394, "A", "port")
    text(345, 394, "RD", "port", "end")

    # --- Sumador PC + 4 ---
    adder(250, 470, 310, 540)
    wire([(232, 525), (250, 525)])
    text(228, 529, "4", "lbl", "end")
    wire([(310, 505), (335, 505), (335, 760), (14, 760), (14, 345), (45, 345)])
    dot(335, 760)
    wire([(335, 760), (1205, 760), (1205, 440), (1230, 440)])
    text(345, 753, "PCPlus4", "lbl")

    # --- Bus de instrucción ---
    wire([(350, 390), (395, 390)], arrow=False)
    text(356, 383, "Instr", "lbl")
    out.append(f'<line class="bus" x1="395" y1="{55 + OY}" x2="395" y2="{520 + OY}"/>')
    for y in (55, 90, 130, 170, 285, 325, 365, 390, 520):
        dot(395, y)
    for y, s in ((55, "[24:20]"), (90, "[6:0]"), (130, "[14:12]"), (170, "[31:25]")):
        wire([(395, y), (460, y)])
        text(402, y - 5, s, "lbl")
    for y, s in ((285, "[19:15]"), (325, "[24:20]"), (365, "[11:7]")):
        wire([(395, y), (460, y)])
        text(402, y - 5, s, "lbl")
    wire([(395, 520), (470, 520)])
    text(402, 515, "[31:7]", "lbl")

    # --- Unidad de control ---
    block(460, 40, 620, 220, "", None, new=True)
    text(468, 198, "Control Unit", "ttl")
    text(468, 212, "u_ctrl", "inst")
    for y, s in ((55, "rs2"), (90, "op"), (130, "funct3"), (170, "funct7")):
        text(465, y + 4, s, "port")
    for y, s in ((56, "ResultSrc"), (74, "MemWrite"), (92, "Jalr"), (110, "Jump"), (128, "Branch"),
                 (146, "ALUControl"), (164, "ALUSrc"), (182, "ALUSrcA"), (200, "ImmSrc")):
        text(616, y + 4, s, "cport", "end")
    wire([(580, 220), (580, 260)], "c")                         # RegWrite
    text(530, 54, "Halt", "cport", "middle")
    wire([(530, 40), (530, 15), (172, 15), (172, 350)], "c")      # Halt -> PC
    text(178, 30, "Halt", "clbl")
    text(586, 245, "RegWrite", "clbl")

    wire([(620, 56), (1245, 56), (1245, 307)], "c")             # ResultSrc
    wire([(620, 74), (1130, 74), (1130, 300)], "c")             # MemWrite
    wire([(620, 92), (1100, 92)], "c")                          # Jalr -> PCSrc[1]
    wire([(620, 110), (1039, 110)], "c")                        # Jump -> OR
    wire([(620, 128), (970, 128)], "c")                         # Branch -> AND
    wire([(620, 146), (905, 146), (905, 307)], "c")             # ALUControl
    wire([(620, 164), (850, 164), (850, 352), (820, 352), (820, 362)], "c")  # ALUSrc
    wire([(620, 182), (820, 182), (820, 269)], "c")             # ALUSrcA
    wire([(620, 200), (645, 200), (645, 470), (535, 470), (535, 490)], "c")  # ImmSrc

    # --- Lógica de PCSrc ---
    and_gate(970, 118)
    or_gate(1035, 100, h=55)
    wire([(1004, 138), (1044, 138)], "c")
    wire([(1075, 127), (1100, 127)], "c")                       # PCSrc[0]
    out.append(f'<rect class="gate" x="1100" y="{84 + OY}" width="8" height="52" rx="2"/>')
    wire([(1104, 84), (1104, -25), (60, -25), (60, 327)], "c", width=2.6)
    text(1112, 100, "[1]", "clbl")
    text(1112, 131, "[0]", "clbl")
    text(66, -6, "PCSrc", "clbl")
    text(600, -31, "PCSrc = {Jalr, Jump | (Branch &amp; BranchCond)}", "note", "middle")

    # --- Banco de registros ---
    block(460, 260, 620, 440, "Register\nFile", "u_rf")
    clock(540, 440)
    for y, s in ((285, "A1"), (325, "A2"), (365, "A3"), (415, "WD3")):
        text(465, y + 4, s, "port")
    text(615, 324, "RD1", "port", "end")
    text(615, 389, "RD2", "port", "end")

    # --- Generador de inmediatos ---
    block(470, 490, 600, 550, "Imm Gen", "u_imm", new=True)

    # --- RD1 / WriteData ---
    wire([(620, 320), (785, 320), (785, 285), (805, 285)])
    text(680, 313, "RD1", "lbl")
    dot(665, 320)
    wire([(665, 320), (665, 230), (690, 230)])
    wire([(620, 385), (805, 385)])
    text(668, 378, "WriteData", "lbl")
    dot(735, 385)
    wire([(735, 385), (735, 260)])
    wire([(735, 385), (735, 495), (1010, 495), (1010, 425), (1030, 425)])

    # --- Comparador de bifurcaciones ---
    block(690, 200, 780, 260, "Branch\nComp", "u_branch", new=True)
    wire([(780, 230), (950, 230), (950, 148), (970, 148)], "c")
    text(786, 223, "BranchCond", "clbl")
    wire([(762, 187), (762, 200)])
    text(757, 192, "[14:12]", "lbl", "end")

    # --- ImmExt ---
    wire([(600, 520), (780, 520)], arrow=False)
    text(610, 513, "ImmExt", "lbl")
    dot(780, 520)
    wire([(780, 520), (780, 440), (805, 440)])
    wire([(780, 520), (780, 585), (880, 585)])

    # --- MUX SrcA: 00 = RD1, 01 = PC (auipc), 10 = 0 (lui) ---
    mux(805, 262, 835, 348, [(285, "00"), (310, "01"), (335, "10")], new=True)
    dot(795, 625)
    wire([(795, 625), (795, 310), (805, 310)])
    text(800, 560, "PC", "lbl")
    wire([(772, 335), (805, 335)])
    text(768, 339, "0", "lbl", "end")
    wire([(835, 305), (870, 305)])
    text(874, 284, "SrcA", "lbl")

    # --- MUX SrcB ---
    mux(805, 355, 835, 470, [(385, "0"), (440, "1")])
    wire([(835, 412), (852, 412), (852, 430), (870, 430)])
    text(840, 448, "SrcB", "lbl")

    # --- ALU ---
    out.append(f'<polygon class="bnew" points="{p(870, 290)} {p(940, 325)} {p(940, 425)} {p(870, 460)} '
               f'{p(870, 390)} {p(885, 375)} {p(870, 360)}"/>')
    text(913, 380, "ALU", "ttl", "middle")
    text(913, 396, "u_alu", "inst", "middle")

    # --- PCTarget ---
    adder(880, 570, 940, 640)
    wire([(940, 605), (965, 605), (965, 720), (30, 720), (30, 390), (45, 390)])
    text(960, 655, "PCTarget", "lbl", "end")

    # --- ALUResult ---
    wire([(940, 375), (1030, 375)])
    text(942, 368, "ALUResult", "lbl")
    dot(1006, 375)
    wire([(1006, 375), (1006, 275), (1215, 275), (1215, 330), (1230, 330)])
    dot(990, 375)
    wire([(990, 375), (990, 800), (22, 800), (22, 435), (45, 435)])
    text(500, 793, "JalrTarget = {ALUResult[31:1], 1'b0}", "lbl")

    # --- Memoria de datos ---
    block(1030, 300, 1170, 450, "Data\nMemory", "u_dmem", new=True)
    wire([(1075, 284), (1075, 300)])
    text(1070, 293, "[14:12]", "lbl", "end")
    text(1075, 313, "funct3", "port", "middle")
    clock(1100, 450)
    text(1035, 379, "A", "port")
    text(1035, 429, "WD", "port")
    text(1165, 389, "RD", "port", "end")
    text(1130, 313, "WE", "cport", "middle")
    wire([(1170, 385), (1230, 385)])
    text(1175, 378, "ReadData", "lbl")

    # --- MUX Result ---
    mux(1230, 300, 1260, 470, [(330, "00"), (385, "01"), (440, "10")])
    text(1245, 488, "u_mux_result", "inst", "middle")
    wire([(1260, 385), (1285, 385), (1285, 680), (440, 680), (440, 415), (460, 415)])
    text(1264, 378, "Result", "lbl")


# ---------------------------------------------------------------- SVG
STYLE = """
  .bg   { fill: #ffffff; }
  .blk  { fill: #f1f5f9; stroke: #334155; stroke-width: 1.8; }
  .bnew { fill: #ecfdf5; stroke: #047857; stroke-width: 1.8; }
  .gate { fill: #eff6ff; stroke: #1d4ed8; stroke-width: 1.6; }
  .wd   { fill: none; stroke: #1f2937; stroke-width: 1.6; stroke-linejoin: round; }
  .wc   { fill: none; stroke: #2563eb; stroke-width: 1.4; stroke-linejoin: round; }
  .bus  { stroke: #1f2937; stroke-width: 3.2; }
  .clk  { fill: none; stroke: #334155; stroke-width: 1.4; }
  .dotd { fill: #1f2937; }
  .dotc { fill: #2563eb; }
  text  { font-family: "Segoe UI", Helvetica, Arial, sans-serif; }
  .ttl  { font-size: 14px; font-weight: 600; fill: #0f172a; }
  .inst { font-family: Consolas, Menlo, monospace; font-size: 10px; fill: #64748b; }
  .port { font-family: Consolas, Menlo, monospace; font-size: 10.5px; fill: #334155; }
  .cport{ font-family: Consolas, Menlo, monospace; font-size: 10.5px; fill: #1d4ed8; }
  .lbl  { font-family: Consolas, Menlo, monospace; font-size: 11px; fill: #1f2937; }
  .clbl { font-family: Consolas, Menlo, monospace; font-size: 11px; fill: #1d4ed8; }
  .note { font-family: Consolas, Menlo, monospace; font-size: 10.5px; fill: #1d4ed8; font-style: italic; }
  .plus { font-size: 22px; font-weight: 600; fill: #0f172a; }
  .head { font-size: 18px; font-weight: 700; fill: #0f172a; }
  .sub  { font-size: 12px; fill: #475569; }
  .leg  { font-size: 12px; fill: #334155; }
"""


def leyenda(y):
    y += OY
    out.append(f'<line class="wd" x1="40" y1="{y}" x2="80" y2="{y}"/>')
    out.append(f'<text class="leg" x="88" y="{y + 4}">Datos</text>')
    out.append(f'<line class="wc" x1="150" y1="{y}" x2="190" y2="{y}"/>')
    out.append(f'<text class="leg" x="198" y="{y + 4}">Control</text>')
    out.append(f'<circle class="dotd" cx="275" cy="{y}" r="3.4"/>')
    out.append(f'<text class="leg" x="285" y="{y + 4}">Unión de cables (los cruces sin punto no se conectan)</text>')
    out.append(f'<rect class="bnew" x="640" y="{y - 9}" width="28" height="18" rx="4"/>')
    out.append(f'<text class="leg" x="676" y="{y + 4}">Bloque modificado en la extensión RV32I</text>')


def main():
    diagrama()
    leyenda(828)
    body = "\n".join(out)
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {H}" width="{W}" height="{H}">
<style>{STYLE}</style>
<defs>
  <marker id="ad" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
    <path d="M0,1 L10,5 L0,9 Z" fill="#1f2937"/></marker>
  <marker id="ac" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">
    <path d="M0,1 L10,5 L0,9 Z" fill="#2563eb"/></marker>
</defs>
<rect class="bg" x="0" y="0" width="{W}" height="{H}" rx="12"/>
<text class="head" x="24" y="32">Datapath RV32I uniciclo</text>
<text class="sub" x="24" y="50">riscv_single_cycle.sv · generado con tools/datapath_svg.py</text>
{body}
</svg>
'''
    dst = os.path.join(os.path.dirname(__file__), "..", "docs", "datapath.svg")
    with open(dst, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg)
    print(os.path.normpath(dst))


if __name__ == "__main__":
    main()
