#!/usr/bin/env python3
"""Add the spptest compile plugin, JUnit and H2 to a generated Basic project and copy the suites in."""
import shutil
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

NS = "http://maven.apache.org/POM/4.0.0"
ET.register_namespace("", NS)


def el(parent, name, text=None):
    child = ET.SubElement(parent, f"{{{NS}}}{name}")
    child.text = text
    return child


project, suites = Path(sys.argv[1]), Path(sys.argv[2])
pom_file = project / "pom.xml"
pom = ET.parse(pom_file)
root = pom.getroot()
deps = root.find(f"{{{NS}}}dependencies")
for g, a, v in (("org.junit.jupiter", "junit-jupiter", "5.10.2"), ("com.h2database", "h2", "2.2.224")):
    d = el(deps, "dependency")
    el(d, "groupId", g)
    el(d, "artifactId", a)
    el(d, "version", v)
    el(d, "scope", "test")
plugins = root.find(f"{{{NS}}}build/{{{NS}}}plugins")
p = el(plugins, "plugin")
el(p, "groupId", "com.servpp")
el(p, "artifactId", "generator")
el(p, "version", "1.0-SNAPSHOT")
ex = el(el(p, "executions"), "execution")
el(el(ex, "goals"), "goal", "spptestcompile")
pom.write(pom_file, encoding="UTF-8", xml_declaration=True)
for path in sorted(suites.rglob("*.spptest")):
    target = project / "src/test/spp" / path.relative_to(suites)
    target.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(path, target)
