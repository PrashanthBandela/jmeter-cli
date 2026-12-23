<?xml version="1.0" encoding="UTF-8"?>
<!--
   Licensed to the Apache Software Foundation (ASF) under one or more
   contributor license agreements. See the NOTICE file distributed with
   this work for additional information regarding copyright ownership.
   The ASF licenses this file to You under the Apache License, Version 2.0
   (the "License"); you may not use this file except in compliance with
   the License. You may obtain a copy of the License at

       http://www.apache.org/licenses/LICENSE-2.0

   Unless required by applicable law or agreed to in writing, software
   distributed under the License is distributed on an "AS IS" BASIS,
   WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
   See the License for the specific language governing permissions and
   limitations under the License.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="1.0">
    <xsl:output method="html" indent="yes" encoding="UTF-8"/>
    <xsl:param name="showData" select="'n'"/>
    <xsl:param name="titleReport" select="'API AUTOMATION'"/>
    <xsl:param name="dateReport" select="'date not defined'"/>
    <xsl:key name="samples-by-label" match="testResults/*" use="@lb"/>

    <xsl:template match="/testResults">
        <xsl:variable name="total" select="count(*)"/>
        <xsl:variable name="passed" select="count(*[@s='true'])"/>
        <xsl:variable name="failed" select="count(*[@s='false'])"/>
        <xsl:text disable-output-escaping="yes">&lt;!DOCTYPE html&gt;</xsl:text>
        <html lang="en">
            <head>
                <meta charset="UTF-8"/>
                <meta name="viewport" content="width=device-width, initial-scale=1"/>
                <title><xsl:value-of select="$titleReport"/> | JMeter report</title>
                <style type="text/css">
                    :root { color-scheme: light; font-family: Inter, "Segoe UI", Arial, sans-serif; color: #17283e; background: #f3f6fa; }
                    * { box-sizing: border-box; }
                    body { margin: 0; line-height: 1.5; }
                    .shell { max-width: 1280px; margin: 0 auto; padding: 38px 28px 64px; }
                    .hero { display: flex; justify-content: space-between; align-items: flex-end; gap: 24px; padding: 36px 40px; border-radius: 20px; background: linear-gradient(120deg, #10243a, #1d4160); color: #fff; box-shadow: 0 16px 34px rgba(20, 42, 64, .13); }
                    .eyebrow { margin: 0 0 8px; color: #9cdbd3; font-size: 11px; font-weight: 700; letter-spacing: .16em; text-transform: uppercase; }
                    h1 { margin: 0; font-size: clamp(26px, 3.2vw, 38px); line-height: 1.15; letter-spacing: -.035em; overflow-wrap: anywhere; }
                    .hero-subtitle { margin: 10px 0 0; color: #b6c8d8; font-size: 14px; }
                    .hero-status { flex: 0 0 auto; padding: 8px 13px; border: 1px solid rgba(255,255,255,.2); border-radius: 999px; background: rgba(255,255,255,.1); font-size: 12px; font-weight: 700; }
                    .metrics { display: grid; grid-template-columns: repeat(6, minmax(0, 1fr)); gap: 14px; margin: 22px 0 34px; }
                    .metric { min-width: 0; padding: 19px 20px; border: 1px solid #e3eaf1; border-radius: 14px; background: #fff; box-shadow: 0 4px 14px rgba(26, 48, 73, .04); }
                    .metric-label { display: block; color: #64758a; font-size: 11px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; }
                    .metric-value { display: block; margin-top: 7px; color: #14283e; font-size: 25px; font-weight: 750; line-height: 1.2; letter-spacing: -.04em; overflow-wrap: anywhere; }
                    .metric-note { display: block; margin-top: 5px; color: #75859a; font-size: 12px; }
                    .metric-failed .metric-value { color: #c33b43; }
                    .section-heading { display: flex; align-items: end; justify-content: space-between; gap: 16px; margin: 0 0 15px; }
                    h2 { margin: 0; color: #172b42; font-size: 21px; letter-spacing: -.025em; }
                    .section-note { margin: 4px 0 0; color: #718198; font-size: 13px; }
                    .section-count { color: #718198; font-size: 12px; font-weight: 600; white-space: nowrap; }
                    .case-list { display: grid; gap: 10px; }
                    .case, .failure-card { border: 1px solid #e1e9f1; border-radius: 14px; background: #fff; box-shadow: 0 4px 14px rgba(26, 48, 73, .035); }
                    summary { cursor: pointer; }
                    summary:focus-visible { outline: 3px solid #2a83ca; outline-offset: 3px; border-radius: 8px; }
                    .case-summary { display: grid; grid-template-columns: minmax(200px, 1fr) repeat(4, minmax(76px, auto)) 18px; align-items: center; gap: 24px; padding: 19px 22px; list-style: none; }
                    .case-summary::-webkit-details-marker, .sample-summary::-webkit-details-marker { display: none; }
                    .case-summary::after { content: "+"; color: #698096; font-size: 22px; font-weight: 400; text-align: center; }
                    .case[open] > .case-summary::after { content: "-"; }
                    .case-name { display: block; color: #172b42; font-size: 15px; font-weight: 700; overflow-wrap: anywhere; }
                    .case-subtitle, .stat-label { display: block; margin-top: 3px; color: #7b8b9b; font-size: 11px; font-weight: 600; }
                    .stat-label { margin: 0 0 2px; text-transform: uppercase; letter-spacing: .05em; }
                    .stat-value { display: block; color: #334960; font-size: 13px; font-weight: 700; white-space: nowrap; }
                    .badge { display: inline-block; padding: 4px 9px; border-radius: 999px; font-size: 11px; font-weight: 700; white-space: nowrap; }
                    .badge-pass { background: #e4f6ed; color: #167447; }
                    .badge-fail { background: #fff0ef; color: #b82f3d; }
                    .case-content { padding: 0 22px 22px; border-top: 1px solid #edf1f5; }
                    .mobile-stats { display: none; }
                    .sample { margin-top: 12px; border: 1px solid #e8edf3; border-radius: 10px; background: #fbfcfe; }
                    .sample-summary { display: flex; flex-wrap: wrap; align-items: center; gap: 10px; padding: 12px 15px; list-style: none; color: #51677e; font-size: 12px; }
                    .sample-summary::before { content: "+"; width: 14px; color: #657f98; font-size: 18px; line-height: 1; text-align: center; }
                    .sample[open] > .sample-summary::before { content: "-"; }
                    .sample-title { color: #263d55; font-size: 13px; font-weight: 700; }
                    .sample-content { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; padding: 4px 15px 16px; }
                    .data-panel { min-width: 0; }
                    h3 { margin: 0 0 10px; color: #263d55; font-size: 13px; }
                    .field-label { display: block; margin: 12px 0 5px; color: #788a9c; font-size: 10px; font-weight: 700; letter-spacing: .07em; text-transform: uppercase; }
                    pre { max-height: 300px; margin: 0; padding: 12px; overflow: auto; border: 1px solid #e6ecf2; border-radius: 8px; background: #fff; color: #344b61; font: 12px/1.55 Consolas, monospace; white-space: pre-wrap; overflow-wrap: anywhere; }
                    .empty-note { margin: 0; color: #8492a2; font-size: 12px; }
                    .failures { margin-top: 34px; }
                    .failure-card { margin-top: 10px; padding: 18px 22px; border-left: 4px solid #e66269; }
                    .failure-heading { display: flex; flex-wrap: wrap; align-items: center; gap: 9px; margin-bottom: 10px; }
                    .failure-heading h3 { margin: 0; font-size: 14px; overflow-wrap: anywhere; }
                    .failure-message { margin-top: 8px; border-color: #f7dedc; background: #fff8f7; color: #85373d; }
                    .empty-state { padding: 28px; border: 1px dashed #cdd9e4; border-radius: 14px; background: #fff; color: #718198; text-align: center; }
                    footer { margin-top: 35px; color: #8a9aab; font-size: 12px; text-align: center; }
                    @media (max-width: 1000px) { .metrics { grid-template-columns: repeat(3, minmax(0, 1fr)); } .case-summary { gap: 14px; } }
                    @media (max-width: 700px) { .shell { padding: 20px 16px 40px; } .hero { align-items: flex-start; flex-direction: column; padding: 26px; } .metrics { grid-template-columns: repeat(2, minmax(0, 1fr)); } .case-summary { grid-template-columns: minmax(0, 1fr) auto 18px; gap: 12px; } .case-summary .case-stat { display: none; } .case-summary .case-status { display: block; } .case-summary::after { grid-column: 3; grid-row: 1; } .mobile-stats { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 12px; margin-top: 14px; } .mobile-stats .stat-value { white-space: normal; overflow-wrap: anywhere; } .sample-content { grid-template-columns: 1fr; } }
                </style>
            </head>
            <body>
                <main class="shell">
                    <header class="hero">
                        <div>
                            <p class="eyebrow">JMeter / Ant report</p>
                            <h1><xsl:value-of select="$titleReport"/></h1>
                            <p class="hero-subtitle">Generated <xsl:value-of select="$dateReport"/></p>
                        </div>
                        <span class="hero-status">
                            <xsl:choose>
                                <xsl:when test="$total = 0">No samples</xsl:when>
                                <xsl:when test="$failed &gt; 0">Failures found</xsl:when>
                                <xsl:otherwise>All samples passed</xsl:otherwise>
                            </xsl:choose>
                        </span>
                    </header>

                    <section class="metrics" aria-label="Test summary">
                        <div class="metric">
                            <span class="metric-label">Total samples</span>
                            <span class="metric-value"><xsl:value-of select="$total"/></span>
                            <span class="metric-note">Recorded requests</span>
                        </div>
                        <div class="metric">
                            <span class="metric-label">Success rate</span>
                            <span class="metric-value">
                                <xsl:choose><xsl:when test="$total &gt; 0"><xsl:value-of select="format-number($passed div $total, '0.00%')"/></xsl:when><xsl:otherwise>-</xsl:otherwise></xsl:choose>
                            </span>
                            <span class="metric-note"><xsl:value-of select="$passed"/> passed</span>
                        </div>
                        <div class="metric metric-failed">
                            <span class="metric-label">Failures</span>
                            <span class="metric-value"><xsl:value-of select="$failed"/></span>
                            <span class="metric-note">Failed samples</span>
                        </div>
                        <div class="metric">
                            <span class="metric-label">Average time</span>
                            <span class="metric-value"><xsl:call-template name="average"><xsl:with-param name="samples" select="*"/></xsl:call-template></span>
                            <span class="metric-note">Per sample</span>
                        </div>
                        <div class="metric">
                            <span class="metric-label">Fastest</span>
                            <span class="metric-value"><xsl:call-template name="extreme"><xsl:with-param name="nodes" select="*/@t"/></xsl:call-template></span>
                            <span class="metric-note">Minimum time</span>
                        </div>
                        <div class="metric">
                            <span class="metric-label">Slowest</span>
                            <span class="metric-value"><xsl:call-template name="extreme"><xsl:with-param name="nodes" select="*/@t"/><xsl:with-param name="order" select="'descending'"/></xsl:call-template></span>
                            <span class="metric-note">Maximum time</span>
                        </div>
                    </section>

                    <section aria-labelledby="test-cases-heading">
                        <div class="section-heading">
                            <div>
                                <h2 id="test-cases-heading">Test cases</h2>
                                <p class="section-note">Expand a case to inspect its individual requests and responses.</p>
                            </div>
                            <span class="section-count"><xsl:value-of select="count(*[generate-id() = generate-id(key('samples-by-label', @lb)[1])])"/> cases</span>
                        </div>
                        <xsl:choose>
                            <xsl:when test="$total = 0"><div class="empty-state">No samples were recorded for this run.</div></xsl:when>
                            <xsl:otherwise>
                                <div class="case-list">
                                    <xsl:for-each select="*[generate-id() = generate-id(key('samples-by-label', @lb)[1])]">
                                        <xsl:variable name="samples" select="key('samples-by-label', @lb)"/>
                                        <xsl:variable name="failures" select="count($samples[@s='false'])"/>
                                        <details class="case">
                                            <summary class="case-summary">
                                                <span>
                                                    <span class="case-name"><xsl:value-of select="@lb"/></span>
                                                    <span class="case-subtitle"><xsl:value-of select="count($samples)"/> samples / <xsl:value-of select="$failures"/> failed</span>
                                                </span>
                                                <span class="case-stat case-status">
                                                    <span class="stat-label">Status</span>
                                                    <xsl:call-template name="status"><xsl:with-param name="failed" select="$failures &gt; 0"/></xsl:call-template>
                                                </span>
                                                <span class="case-stat">
                                                    <span class="stat-label">Success</span>
                                                    <span class="stat-value"><xsl:value-of select="format-number(count($samples[@s='true']) div count($samples), '0.00%')"/></span>
                                                </span>
                                                <span class="case-stat">
                                                    <span class="stat-label">Average</span>
                                                    <span class="stat-value"><xsl:call-template name="average"><xsl:with-param name="samples" select="$samples"/></xsl:call-template></span>
                                                </span>
                                                <span class="case-stat">
                                                    <span class="stat-label">Min / max</span>
                                                    <span class="stat-value"><xsl:call-template name="extreme"><xsl:with-param name="nodes" select="$samples/@t"/></xsl:call-template> / <xsl:call-template name="extreme"><xsl:with-param name="nodes" select="$samples/@t"/><xsl:with-param name="order" select="'descending'"/></xsl:call-template></span>
                                                </span>
                                            </summary>
                                            <div class="case-content">
                                                <div class="mobile-stats">
                                                    <span><span class="stat-label">Success</span><span class="stat-value"><xsl:value-of select="format-number(count($samples[@s='true']) div count($samples), '0.00%')"/></span></span>
                                                    <span><span class="stat-label">Average</span><span class="stat-value"><xsl:call-template name="average"><xsl:with-param name="samples" select="$samples"/></xsl:call-template></span></span>
                                                    <span><span class="stat-label">Min / max</span><span class="stat-value"><xsl:call-template name="extreme"><xsl:with-param name="nodes" select="$samples/@t"/></xsl:call-template> / <xsl:call-template name="extreme"><xsl:with-param name="nodes" select="$samples/@t"/><xsl:with-param name="order" select="'descending'"/></xsl:call-template></span></span>
                                                </div>
                                                <xsl:for-each select="$samples">
                                                    <details class="sample">
                                                        <summary class="sample-summary">
                                                            <span class="sample-title"><xsl:value-of select="@lb"/><xsl:if test="count($samples) &gt; 1"> #<xsl:value-of select="position()"/></xsl:if></span>
                                                            <xsl:call-template name="status"><xsl:with-param name="failed" select="@s='false'"/></xsl:call-template>
                                                            <xsl:if test="@rc or @rm"><span>Response: <xsl:value-of select="@rc"/><xsl:text> </xsl:text><xsl:value-of select="@rm"/></span></xsl:if>
                                                            <span><xsl:value-of select="@t"/> ms</span>
                                                            <xsl:if test="@tn"><span>Thread: <xsl:value-of select="@tn"/></span></xsl:if>
                                                        </summary>
                                                        <div class="sample-content">
                                                            <div class="data-panel">
                                                                <h3>Request</h3>
                                                                <xsl:call-template name="field"><xsl:with-param name="label" select="'URL'"/><xsl:with-param name="value" select="java.net.URL"/></xsl:call-template>
                                                                <xsl:call-template name="field"><xsl:with-param name="label" select="'Headers'"/><xsl:with-param name="value" select="requestHeader"/></xsl:call-template>
                                                                <xsl:call-template name="field"><xsl:with-param name="label" select="'Request data'"/><xsl:with-param name="value" select="samplerData"/></xsl:call-template>
                                                                <xsl:call-template name="field"><xsl:with-param name="label" select="'Query string'"/><xsl:with-param name="value" select="queryString"/></xsl:call-template>
                                                                <xsl:if test="not(java.net.URL or requestHeader or samplerData or queryString)"><p class="empty-note">No request data was recorded.</p></xsl:if>
                                                            </div>
                                                            <div class="data-panel">
                                                                <h3>Response</h3>
                                                                <xsl:call-template name="field"><xsl:with-param name="label" select="'Headers'"/><xsl:with-param name="value" select="responseHeader"/></xsl:call-template>
                                                                <xsl:call-template name="field"><xsl:with-param name="label" select="'Body'"/><xsl:with-param name="value" select="responseData"/></xsl:call-template>
                                                                <xsl:if test="not(responseHeader or responseData)"><p class="empty-note">No response data was recorded.</p></xsl:if>
                                                            </div>
                                                        </div>
                                                    </details>
                                                </xsl:for-each>
                                            </div>
                                        </details>
                                    </xsl:for-each>
                                </div>
                            </xsl:otherwise>
                        </xsl:choose>
                    </section>

                    <xsl:if test="$failed &gt; 0">
                        <section class="failures" aria-labelledby="failures-heading">
                            <div class="section-heading">
                                <div><h2 id="failures-heading">Failure details</h2><p class="section-note">Assertion messages and response errors from failed samples.</p></div>
                                <span class="section-count"><xsl:value-of select="$failed"/> failed</span>
                            </div>
                            <xsl:for-each select="*[@s='false']">
                                <article class="failure-card">
                                    <div class="failure-heading"><h3><xsl:value-of select="@lb"/></h3><span class="badge badge-fail">Failed</span><span class="section-count"><xsl:value-of select="@rc"/><xsl:text> </xsl:text><xsl:value-of select="@rm"/></span></div>
                                    <xsl:choose>
                                        <xsl:when test="assertionResult[failure='true' or error='true']">
                                            <xsl:for-each select="assertionResult[failure='true' or error='true']"><pre class="failure-message"><xsl:value-of select="failureMessage"/></pre></xsl:for-each>
                                        </xsl:when>
                                        <xsl:otherwise><pre class="failure-message"><xsl:value-of select="@rc"/><xsl:text> </xsl:text><xsl:value-of select="@rm"/></pre></xsl:otherwise>
                                    </xsl:choose>
                                    <xsl:if test="$showData = 'y' and responseData"><span class="field-label">Response data</span><pre><xsl:value-of select="responseData"/></pre></xsl:if>
                                </article>
                            </xsl:for-each>
                        </section>
                    </xsl:if>
                    <footer>Generated from JMeter XML results with Apache Ant.</footer>
                </main>
            </body>
        </html>
    </xsl:template>

    <xsl:template name="status">
        <xsl:param name="failed"/>
        <xsl:choose>
            <xsl:when test="$failed"><span class="badge badge-fail">Failed</span></xsl:when>
            <xsl:otherwise><span class="badge badge-pass">Passed</span></xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="field">
        <xsl:param name="label"/>
        <xsl:param name="value"/>
        <xsl:if test="string-length($value) &gt; 0"><span class="field-label"><xsl:value-of select="$label"/></span><pre><xsl:value-of select="$value"/></pre></xsl:if>
    </xsl:template>

    <xsl:template name="average">
        <xsl:param name="samples"/>
        <xsl:choose>
            <xsl:when test="count($samples) &gt; 0"><xsl:value-of select="format-number(sum($samples/@t) div count($samples), '0')"/> ms</xsl:when>
            <xsl:otherwise>-</xsl:otherwise>
        </xsl:choose>
    </xsl:template>

    <xsl:template name="extreme">
        <xsl:param name="nodes"/>
        <xsl:param name="order" select="'ascending'"/>
        <xsl:choose>
            <xsl:when test="not($nodes)">-</xsl:when>
            <xsl:otherwise><xsl:for-each select="$nodes"><xsl:sort data-type="number" order="{$order}"/><xsl:if test="position() = 1"><xsl:value-of select="format-number(number(.), '0')"/> ms</xsl:if></xsl:for-each></xsl:otherwise>
        </xsl:choose>
    </xsl:template>
</xsl:stylesheet>
