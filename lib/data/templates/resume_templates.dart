import 'package:flutter/material.dart';

import '../../models/editor_element.dart';
import '../catalog.dart';

const _ink = Color(0xFF111111);
const _serif = 'Martel';

/// Built-in Resume category starter templates.
final resumeTemplates = <TemplateItem>[
  TemplateItem(
    name: 'Black and White Minimalist Resume',
    category: 'Resume',
    width: 1240,
    height: 1754,
    color: _ink,
    backgroundColor: Colors.white,
    colors: ['black', 'white', 'grey', 'monochrome'],
    keywords: ['resume', 'cv', 'biodata', 'job', 'minimal', 'serif'],
    buildElements: (w, h, id) => [
      // Centered serif name.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.040,
        width: w * 0.83,
        height: h * 0.055,
        zIndex: 1,
        text: 'Isabel Mercado',
        fontFamily: _serif,
        fontSize: w * 0.044,
        bold: true,
        color: _ink,
        textAlign: 'center',
        lineHeight: 1.1,
      ),
      // Contact line.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.097,
        width: w * 0.83,
        height: h * 0.025,
        zIndex: 2,
        text:
            'reallygreatsite@gmail.com | +123-456-7890 | www.reallygreatsite.com',
        fontFamily: _serif,
        fontSize: w * 0.017,
        color: _ink,
        textAlign: 'center',
        lineHeight: 1.2,
      ),

      // SECTION: PROFILE
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.152,
        width: w * 0.83,
        height: h * 0.026,
        zIndex: 3,
        text: 'PROFILE',
        fontFamily: _serif,
        fontSize: w * 0.021,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.1,
      ),
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.085,
        y: h * 0.181,
        width: w * 0.83,
        height: h * 0.0016,
        zIndex: 4,
        locked: true,
        color: _ink,
      ),
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.189,
        width: w * 0.83,
        height: h * 0.098,
        zIndex: 5,
        text:
            'Fresh graduate in Communication with experience as an admin and multimedia staff at Ingoude Company. Experienced in managing digital communication, organizing data and documents, and working in a structured and detail-oriented way. Known as a responsible, responsive, and adaptable person who is eager to keep learning and growing in administrative and operational roles.',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.45,
      ),

      // SECTION: EDUCATION
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.305,
        width: w * 0.83,
        height: h * 0.026,
        zIndex: 6,
        text: 'EDUCATION',
        fontFamily: _serif,
        fontSize: w * 0.021,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.1,
      ),
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.085,
        y: h * 0.332,
        width: w * 0.83,
        height: h * 0.0016,
        zIndex: 7,
        locked: true,
        color: _ink,
      ),
      // Education left column.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.341,
        width: w * 0.45,
        height: h * 0.075,
        zIndex: 8,
        text:
            'Universitas Fauget\nBachelor of Communication\nCumulative GPA: 3.89/4.0',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.45,
      ),
      // Education right column (location + dates).
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.545,
        y: h * 0.341,
        width: w * 0.37,
        height: h * 0.05,
        zIndex: 9,
        text: 'Anywhere St., Any City\nSept, 2020 - Jul 2024',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        color: _ink,
        textAlign: 'right',
        lineHeight: 1.45,
      ),

      // SECTION: WORK EXPERIENCE
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.430,
        width: w * 0.83,
        height: h * 0.026,
        zIndex: 10,
        text: 'WORK EXPERIENCE',
        fontFamily: _serif,
        fontSize: w * 0.021,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.1,
      ),
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.085,
        y: h * 0.457,
        width: w * 0.83,
        height: h * 0.0016,
        zIndex: 11,
        locked: true,
        color: _ink,
      ),
      // Job 1: company + role (left), location + dates (right).
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.467,
        width: w * 0.45,
        height: h * 0.05,
        zIndex: 12,
        text: 'Ingoude Company\nAdmin and Multimedia Staff',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.45,
      ),
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.545,
        y: h * 0.467,
        width: w * 0.37,
        height: h * 0.05,
        zIndex: 13,
        text: 'Anywhere St., Any City\nFeb 2023 - Present',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        color: _ink,
        textAlign: 'right',
        lineHeight: 1.45,
      ),
      // Job 1 bullets.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.095,
        y: h * 0.528,
        width: w * 0.82,
        height: h * 0.14,
        zIndex: 14,
        text:
            '• Lorem ipsum dolor sit amet, consectetur adipiscing elit. Quisque non elit mauris. Cras euismod, metus ac finibus finibus, felis dui suscipit purus, a maximus leo ligula at dolor.\n'
            '• Lorem ipsum dolor sit amet, consectetur adipiscing elit. Quisque non elit mauris. Cras euismod, metus ac finibus finibus, felis dui suscipit purus, a maximus leo ligula at dolor.\n'
            '• Lorem ipsum dolor sit amet, consectetur adipiscing elit. Quisque non elit mauris. Cras euismod, metus ac finibus finibus, felis dui suscipit purus, a maximus leo ligula at dolor.',
        fontFamily: _serif,
        fontSize: w * 0.0155,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.4,
      ),
      // Job 2: company + role (left), location + dates (right).
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.674,
        width: w * 0.45,
        height: h * 0.05,
        zIndex: 15,
        text: 'Ingoude Company\nIntern of Multimedia',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.45,
      ),
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.545,
        y: h * 0.674,
        width: w * 0.37,
        height: h * 0.05,
        zIndex: 16,
        text: 'Anywhere St., Any City\nDec 2022 - Feb 2023',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        color: _ink,
        textAlign: 'right',
        lineHeight: 1.45,
      ),
      // Job 2 bullets.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.095,
        y: h * 0.735,
        width: w * 0.82,
        height: h * 0.14,
        zIndex: 17,
        text:
            '• Lorem ipsum dolor sit amet, consectetur adipiscing elit. Quisque non elit mauris. Cras euismod, metus ac finibus finibus, felis dui suscipit purus, a maximus leo ligula at dolor.\n'
            '• Lorem ipsum dolor sit amet, consectetur adipiscing elit. Quisque non elit mauris. Cras euismod, metus ac finibus finibus, felis dui suscipit purus, a maximus leo ligula at dolor.\n'
            '• Lorem ipsum dolor sit amet, consectetur adipiscing elit. Quisque non elit mauris. Cras euismod, metus ac finibus finibus, felis dui suscipit purus, a maximus leo ligula at dolor.',
        fontFamily: _serif,
        fontSize: w * 0.0155,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.4,
      ),

      // SECTION: SKILL
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.880,
        width: w * 0.83,
        height: h * 0.026,
        zIndex: 18,
        text: 'SKILL',
        fontFamily: _serif,
        fontSize: w * 0.021,
        bold: true,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.1,
      ),
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.085,
        y: h * 0.907,
        width: w * 0.83,
        height: h * 0.0016,
        zIndex: 19,
        locked: true,
        color: _ink,
      ),
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.085,
        y: h * 0.917,
        width: w * 0.83,
        height: h * 0.072,
        zIndex: 20,
        text:
            'Technical skill : Data Entry, Design, Video Editor\n'
            'Soft skill : Collaboration, Creative, Communication, Critical thinking\n'
            'Language : English (Fluent), Indonesian (Fluent)',
        fontFamily: _serif,
        fontSize: w * 0.0165,
        color: _ink,
        textAlign: 'left',
        lineHeight: 1.45,
      ),
    ],
  ),
  TemplateItem(
    name: 'Black and White Monochrome CV',
    category: 'Resume',
    width: 1240,
    height: 1754,
    color: _ink,
    backgroundColor: Colors.white,
    colors: ['black', 'white', 'grey', 'monochrome'],
    keywords: ['resume', 'cv', 'biodata', 'job', 'modern', 'profile'],
    buildElements: (w, h, id) =>
        _resume2Elements(w, h, id, _bar),
  ),
];

const _bar = Color(0xFFEBEBEB);

/// Shared section header: light gray strip with bold caps text.
List<EditorElement> _sectionHeader(
  double w,
  double h,
  String Function() id,
  String title,
  double y,
  int z,
) => [
  EditorElement(
    id: id(),
    type: ElementType.shape,
    shape: ShapeType.rectangle,
    x: w * 0.05,
    y: h * y,
    width: w * 0.90,
    height: h * 0.026,
    zIndex: z,
    locked: true,
    color: _bar,
  ),
  EditorElement(
    id: id(),
    type: ElementType.text,
    x: w * 0.062,
    y: h * (y + 0.0035),
    width: w * 0.87,
    height: h * 0.021,
    zIndex: z + 1,
    text: title,
    fontFamily: 'Montserrat',
    fontSize: w * 0.018,
    bold: true,
    color: _ink,
    textAlign: 'left',
    lineHeight: 1.1,
  ),
];

List<EditorElement> _resume2Elements(
  double w,
  double h,
  String Function() id,
  Color bar,
) {
  final els = <EditorElement>[];
  var z = 1;
  void add(EditorElement e) => els.add(e);

  // Header: name, title, contact strip.
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.05,
      y: h * 0.048,
      width: w * 0.90,
      height: h * 0.045,
      zIndex: z++,
      text: 'PRIYA LAMA',
      fontFamily: 'Montserrat',
      fontSize: w * 0.044,
      bold: true,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.1,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.05,
      y: h * 0.099,
      width: w * 0.90,
      height: h * 0.024,
      zIndex: z++,
      text: 'MARKETING COORDINATOR',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0205,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.shape,
      shape: ShapeType.rectangle,
      x: w * 0.045,
      y: h * 0.133,
      width: w * 0.91,
      height: h * 0.030,
      zIndex: z++,
      locked: true,
      color: bar,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.06,
      y: h * 0.139,
      width: w * 0.88,
      height: h * 0.020,
      zIndex: z++,
      text:
          '+977-980-123-4567  |  priya.lama@example.com  |  Baneshwor, Kathmandu',
      fontFamily: 'Montserrat',
      fontSize: w * 0.016,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );

  // PROFILE
  els.addAll(_sectionHeader(w, h, id, 'PROFILE', 0.176, z));
  z += 2;
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.055,
      y: h * 0.212,
      width: w * 0.89,
      height: h * 0.072,
      zIndex: z++,
      text:
          'Marketing coordinator with four years of experience planning campaigns, managing social media content and reporting on performance. Comfortable coordinating cross-functional teams, keeping brand messaging consistent and turning campaign data into clear next steps.',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.45,
    ),
  );

  // PROFESSIONAL EXPERIENCE
  els.addAll(_sectionHeader(w, h, id, 'PROFESSIONAL EXPERIENCE', 0.280, z));
  z += 2;
  // Entry 1
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.055,
      y: h * 0.314,
      width: w * 0.62,
      height: h * 0.021,
      zIndex: z++,
      text: 'Marketing Coordinator - Vivid Marketing',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.66,
      y: h * 0.314,
      width: w * 0.285,
      height: h * 0.021,
      zIndex: z++,
      text: 'Jan 2024 - Present',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'right',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.065,
      y: h * 0.341,
      width: w * 0.88,
      height: h * 0.056,
      zIndex: z++,
      text:
          '• Managed digital marketing campaigns and social media content.\n'
          '• Analyzed campaign performance and prepared weekly reports.\n'
          '• Collaborated with design and sales teams on brand promotions.',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.45,
    ),
  );
  // Entry 2
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.055,
      y: h * 0.404,
      width: w * 0.62,
      height: h * 0.021,
      zIndex: z++,
      text: 'Marketing Assistant - Union & Co',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.66,
      y: h * 0.404,
      width: w * 0.285,
      height: h * 0.021,
      zIndex: z++,
      text: 'Jun 2022 - Dec 2023',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'right',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.065,
      y: h * 0.431,
      width: w * 0.88,
      height: h * 0.072,
      zIndex: z++,
      text:
          '• Assisted in developing promotional materials and campaign plans.\n'
          '• Coordinated content updates across the website and social channels.\n'
          '• Conducted market research and tracked competitor activity.\n'
          '• Prepared monthly campaign insight summaries for the team.',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.45,
    ),
  );
  // Entry 3
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.055,
      y: h * 0.508,
      width: w * 0.62,
      height: h * 0.021,
      zIndex: z++,
      text: 'Content Associate - Nova Retail Group',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.66,
      y: h * 0.508,
      width: w * 0.285,
      height: h * 0.021,
      zIndex: z++,
      text: 'Aug 2021 - May 2022',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'right',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.065,
      y: h * 0.535,
      width: w * 0.88,
      height: h * 0.056,
      zIndex: z++,
      text:
          '• Wrote product copy and scheduled posts for seasonal launches.\n'
          '• Tracked engagement metrics and suggested content improvements.\n'
          '• Supported in-store events with printed and digital collateral.',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.45,
    ),
  );

  // EDUCATION
  els.addAll(_sectionHeader(w, h, id, 'EDUCATION', 0.600, z));
  z += 2;
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.055,
      y: h * 0.632,
      width: w * 0.62,
      height: h * 0.021,
      zIndex: z++,
      text: 'Bachelor of Business Administration',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.66,
      y: h * 0.632,
      width: w * 0.285,
      height: h * 0.021,
      zIndex: z++,
      text: 'Sep 2017 - Dec 2021',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      bold: true,
      color: _ink,
      textAlign: 'right',
      lineHeight: 1.2,
    ),
  );
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.055,
      y: h * 0.658,
      width: w * 0.89,
      height: h * 0.020,
      zIndex: z++,
      text: 'Major in Marketing, North Valley University',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.2,
    ),
  );

  // PROFESSIONAL SKILLS
  els.addAll(_sectionHeader(w, h, id, 'PROFESSIONAL SKILLS', 0.690, z));
  z += 2;
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.065,
      y: h * 0.722,
      width: w * 0.88,
      height: h * 0.092,
      zIndex: z++,
      text:
          '• Digital Marketing\n'
          '• Market Research\n'
          '• Project Coordination\n'
          '• Communication\n'
          '• Time Management',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.45,
    ),
  );

  // ADDITIONAL INFORMATION
  els.addAll(
    _sectionHeader(w, h, id, 'ADDITIONAL INFORMATION', 0.820, z),
  );
  z += 2;
  add(
    EditorElement(
      id: id(),
      type: ElementType.text,
      x: w * 0.065,
      y: h * 0.852,
      width: w * 0.88,
      height: h * 0.120,
      zIndex: z++,
      text:
          '• Languages: English, Nepali, Hindi.\n'
          '• Certifications: Digital Marketing Certificate, Content Strategy Certificate, Customer Engagement Certificate.\n'
          '• Awards/Activities: Best Campaign Lead (2023), Innovation Award (2022), Volunteer Coordinator (2021).',
      fontFamily: 'Montserrat',
      fontSize: w * 0.0165,
      color: _ink,
      textAlign: 'left',
      lineHeight: 1.45,
    ),
  );

  return els;
}
