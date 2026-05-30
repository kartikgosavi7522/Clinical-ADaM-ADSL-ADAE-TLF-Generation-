/*=============================================================================
  Project   : ADaM Dataset Creation & TLF Generation - Statistical Programming
  Dataset   : ADLB - Laboratory Analysis Dataset
  Standard  : CDISC ADaM v2.1
  Programmer: Kartik Mohan Gosavi
  Date      : May 2025
  Purpose   : Develop ADLB from SDTM LB domain with baseline & shift analysis
=============================================================================*/

/* ── Step 1: Define Library Path ─────────────────────────────────────────── */
libname sdtm   "C:\ADaM_Project\sdtm";
libname adam   "C:\ADaM_Project\adam";

/* ── Step 2: Simulate SDTM LB Input Data ────────────────────────────────── */
data sdtm.lb;
    infile datalines dsd;
    input STUDYID $ USUBJID $ LBSEQ LBTESTCD $ LBTEST $
          LBCAT $ LBORRES $ LBORRESU $ LBSTRESN LBSTRESU $
          LBSTNRLO LBSTNRHI LBNRIND $ LBBLFL $ VISIT $ VISITNUM LBDTC $;
    datalines;
ONCO-2024-001,ONCO-2024-001-001,1,HGB,Hemoglobin,HEMATOLOGY,13.5,g/dL,13.5,g/dL,12.0,17.5,NORMAL,Y,BASELINE,1,2024-03-01
ONCO-2024-001,ONCO-2024-001-001,2,HGB,Hemoglobin,HEMATOLOGY,12.8,g/dL,12.8,g/dL,12.0,17.5,NORMAL,N,WEEK4,2,2024-04-01
ONCO-2024-001,ONCO-2024-001-001,3,WBC,White Blood Cell Count,HEMATOLOGY,6.2,10^9/L,6.2,10^9/L,4.0,11.0,NORMAL,Y,BASELINE,1,2024-03-01
ONCO-2024-001,ONCO-2024-001-001,4,WBC,White Blood Cell Count,HEMATOLOGY,5.8,10^9/L,5.8,10^9/L,4.0,11.0,NORMAL,N,WEEK4,2,2024-04-01
ONCO-2024-001,ONCO-2024-001-002,5,HGB,Hemoglobin,HEMATOLOGY,11.2,g/dL,11.2,g/dL,12.0,17.5,LOW,Y,BASELINE,1,2024-03-01
ONCO-2024-001,ONCO-2024-001-002,6,HGB,Hemoglobin,HEMATOLOGY,10.5,g/dL,10.5,g/dL,12.0,17.5,LOW,N,WEEK4,2,2024-04-01
ONCO-2024-001,ONCO-2024-001-002,7,ALT,Alanine Aminotransferase,CHEMISTRY,25,U/L,25,U/L,7.0,56.0,NORMAL,Y,BASELINE,1,2024-03-01
ONCO-2024-001,ONCO-2024-001-002,8,ALT,Alanine Aminotransferase,CHEMISTRY,45,U/L,45,U/L,7.0,56.0,NORMAL,N,WEEK4,2,2024-04-01
ONCO-2024-001,ONCO-2024-001-003,9,HGB,Hemoglobin,HEMATOLOGY,14.1,g/dL,14.1,g/dL,12.0,17.5,NORMAL,Y,BASELINE,1,2024-03-05
ONCO-2024-001,ONCO-2024-001-003,10,HGB,Hemoglobin,HEMATOLOGY,13.9,g/dL,13.9,g/dL,12.0,17.5,NORMAL,N,WEEK4,2,2024-04-05
ONCO-2024-001,ONCO-2024-001-003,11,CREAT,Creatinine,CHEMISTRY,0.9,mg/dL,0.9,mg/dL,0.6,1.2,NORMAL,Y,BASELINE,1,2024-03-05
ONCO-2024-001,ONCO-2024-001-003,12,CREAT,Creatinine,CHEMISTRY,1.1,mg/dL,1.1,mg/dL,0.6,1.2,NORMAL,N,WEEK4,2,2024-04-05
;
run;

/* ── Step 3: Merge LB with ADSL ─────────────────────────────────────────── */
proc sort data=sdtm.lb;   by USUBJID; run;
proc sort data=adam.adsl; by USUBJID; run;

data adlb_merge;
    merge sdtm.lb  (in=inLB)
          adam.adsl(in=inADSL keep=USUBJID TRT01A TRT01AN TRT01P TRT01PN SAFFL);
    by USUBJID;
    if inLB;
run;

/* ── Step 4: Get Baseline Values ────────────────────────────────────────── */
data baseline_vals;
    set adlb_merge;
    where LBBLFL = "Y";
    BASE = LBSTRESN;
    BNRIND = LBNRIND;   /* Baseline Normal Range Indicator */
    keep USUBJID LBTESTCD BASE BNRIND;
run;

/* ── Step 5: Merge Baseline back and Create ADLB ────────────────────────── */
proc sort data=adlb_merge;  by USUBJID LBTESTCD; run;
proc sort data=baseline_vals; by USUBJID LBTESTCD; run;

data adam.adlb;
    merge adlb_merge   (in=inLB)
          baseline_vals(in=inBASE);
    by USUBJID LBTESTCD;
    if inLB;

    /* ADaM required variables */
    STUDYID = "ONCO-2024-001";
    DOMAIN  = "ADLB";
    PARAM   = LBTEST;
    PARAMCD = LBTESTCD;
    AVAL    = LBSTRESN;    /* Analysis Value */
    AVALC   = LBORRES;     /* Analysis Value (character) */
    AVALU   = LBSTRESU;    /* Analysis Value Units */

    /* ── Change from Baseline ── */
    if not missing(AVAL) and not missing(BASE) then
        CHG = AVAL - BASE;

    /* ── Percent Change from Baseline ── */
    if not missing(BASE) and BASE ne 0 then
        PCHG = ((AVAL - BASE) / BASE) * 100;

    /* ── Analysis Date ── */
    ADT = input(LBDTC, ?? yymmdd10.);
    format ADT date9.;

    /* ── Baseline Flag ── */
    ABLFL = LBBLFL;

    /* ── Post-Baseline Flag ── */
    if LBBLFL ne "Y" then AVISIT = VISIT;
    else AVISIT = "Baseline";

    AVISITN = VISITNUM;

    /* ── Normal Range Indicator ── */
    ANRIND = LBNRIND;

    /* ── Shift from Baseline ── */
    /* Baseline Normal Range Indicator already in BNRIND */
    SHIFT = "";
    if not missing(BNRIND) and not missing(ANRIND) then
        SHIFT = cats(BNRIND, " to ", ANRIND);

    /* ── Analysis Normal Range ── */
    ANRLO = LBSTNRLO;
    ANRHI = LBSTNRHI;

    /* Keep and Label */
    keep STUDYID USUBJID DOMAIN LBSEQ
         PARAM PARAMCD LBCAT
         AVAL AVALC AVALU BASE CHG PCHG
         ANRIND BNRIND SHIFT ANRLO ANRHI
         ABLFL AVISIT AVISITN ADT LBDTC
         TRT01A TRT01AN TRT01P TRT01PN SAFFL;

    label STUDYID  = "Study Identifier"
          USUBJID  = "Unique Subject Identifier"
          PARAM    = "Parameter"
          PARAMCD  = "Parameter Code"
          LBCAT    = "Lab Category"
          AVAL     = "Analysis Value"
          AVALC    = "Analysis Value (character)"
          AVALU    = "Analysis Value Units"
          BASE     = "Baseline Value"
          CHG      = "Change from Baseline"
          PCHG     = "Percent Change from Baseline"
          ANRIND   = "Analysis Normal Range Indicator"
          BNRIND   = "Baseline Normal Range Indicator"
          SHIFT    = "Shift from Baseline"
          ABLFL    = "Baseline Record Flag"
          AVISIT   = "Analysis Visit"
          AVISITN  = "Analysis Visit (N)"
          TRT01A   = "Actual Treatment"
          SAFFL    = "Safety Population Flag";
run;

/* ── Step 6: QC - Shift Table ───────────────────────────────────────────── */
proc freq data=adam.adlb;
    where ABLFL ne "Y" and SAFFL = "Y";
    tables PARAMCD * SHIFT / missing;
    title "ADLB - Shift Table: Baseline to Post-Baseline by Parameter";
run;

/* ── Step 7: Mean Change from Baseline by Treatment ────────────────────── */
proc means data=adam.adlb n mean std min max;
    where ABLFL ne "Y" and SAFFL = "Y";
    class TRT01A PARAMCD;
    var CHG PCHG;
    title "ADLB - Mean Change from Baseline by Treatment Group";
run;
