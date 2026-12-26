# Fixing PHP2Shell<br>A Retrospective <!-- .element: style="font-size: 1.9em; text-wrap: balance" -->

Volker "edorian" Dusch <!-- .element: style="text-align: center" -->

<small style="width:100%; text-align: center">Ecosystem Security Lead at The PHP Foundation</small>

Nora Dossche <!-- .element: style="text-align: center" -->

<small style="width:100%; text-align: center">php-src core maintainer and PhD student at Ghent University</small>

40C3 · Hamburg · 28 December 2026 <!-- .element: style="text-align: center" -->

---

### Intro

Nora <!-- .element: class="fragment" -->

- PhD student at Ghent University, working on SAST <!-- .element: class="fragment" -->
- Volunteer PHP core maintainer <!-- .element: class="fragment" -->

Volker <!-- .element: class="fragment" -->

- Ecosystem Security Lead at The PHP Foundation <!-- .element: class="fragment" -->
- PHP 8.5 Release Manager <!-- .element: class="fragment" -->
- Working at Tideways on PHP performance tooling <!-- .element: class="fragment" -->

Thank you to Tideways for making this work possible. <!-- .element: class="fragment" -->

---

## Agenda

- An introduction to PHP
- php2shell: discovery, exploit and remediation
- Learnings and the way forward

---

### PHP's history

A programming language built for the web. Since 1995.

Empowering people to create.

Alongside Perl, PHP enabled beginners to build things for the web and express themselves. <!-- .element: class="fragment" -->

In recent years, more of this education happens in the Python and JavaScript communities. <!-- .element: class="fragment" -->

---

### PHP today - The language

Community-owned and community-driven.<br/>Not dependent on a corporation.

A fast, memory-safe, dynamically typed,<br>easily scalable interpreted language. <!-- .element: class="fragment" -->

Mature tooling and ecosystem<br>for the full software lifecycle. <!-- .element: class="fragment" -->

---

### PHP today - Users

Wikipedia, CMSs, e-commerce, e-learning, ...

Profitable businesses.

Self-hosted FOSS, a backbone of digital sovereignty. <!-- .element: class="fragment" -->

Many similarities to the Ruby community. <!-- .element: class="fragment" -->

---

### Modern PHP

OOP similar to Java's object model.

Static analysis before deployment.<br>Types enforced at runtime.

```php
<?php
final readonly class PoolConfig {
    public function __construct(public int $workers) {}
}

$config = new PoolConfig(workers: 4); // OK

$input = json_decode('{"workers":"many"}', associative: true);
$config = new PoolConfig($input['workers']); // TypeError Exception
```

```text
Argument #1 ($workers) must be of type int, string given
```

---

### PHP's security history

**2012: CVE-2012-0830**<br/>
RCE during request parameter processing.

**2019: CVE-2019-11043**<br/>
Unauthenticated RCE in uncommon nginx/PHP-FPM setups.

**2024: CVE-2024-4577**<br/>
Windows PHP-CGI argument injection via character conversion.

---

### Security releases

PHP is released once every 4 weeks.

Since 2020, ~40% of releases included a security fix.

None of them required coordination on this scale.

We haven't had much practice. <!-- .element: class="fragment" -->

---

# PHP2Shell discovery

---

### 2024 - OSTIF/Quarkslab Audit

Big security audit of php-src thanks to<br/>
the Sovereign Tech Fund

A lot of fixes were released.

https://ostif.org/php-audit-complete/

https://blog.quarkslab.com/security-audit-of-php-src.html

---

### Early signs

During one of these fixes, a php-src developer found the first signs of the OOM problem.

No concrete exploit.

Several possible ideas for fixes, each with trade-offs and BC considerations. <!-- .element: class="fragment" -->

Meanwhile: Tons of concrete work and things to fix from the audit and other reports. These got priority. <!-- .element: class="fragment" -->

---

### The rise of agentic security research

In 2025, we saw a steep rise of low-quality "slop" security reporting

To help open source, in  March 2026 the Linux Foundation announced a grant to strengthen open source security

https://www.linuxfoundation.org/press/linux-foundation-announces-12.5-million-in-grant-funding-from-leading-organizations-to-advance-open-source-security

---

### The SEiRs program

**Security Engineers in Residence**<br>supporting their communities

> Alpha-Omega’s mission is to protect society by catalyzing sustainable security improvements across open source.

Creation of the Ecosystem Security Team<br> at the PHP Foundation

https://alpha-omega.dev/ - https://seirs.dev/ 

---

### SEiRs - Tasks

<ul>
<li class="fragment"><strong>Rapid response</strong><br/>Help in moments of urgency</li>
<li class="fragment"><strong>Triage and disclosure</strong><br/>Report issues while respecting maintainer bandwidth</li>
<li class="fragment"><strong>Cross-ecosystem collaboration</strong><br/>Build up open source resources across languages</li>
<li class="fragment"><strong>Tooling</strong><br/>Ensure access to models and scanning budget</li>
<li class="fragment"><strong>Storytelling</strong><br/>Provide reassurance and share learnings</li>
</ul>

---

### The audit that found PHP2Shell

Part of our ecosystem security work<br> is arranging audits for PHP projects.

I reached out to Patch the Planet. <!-- .element: class="fragment" -->

Calif got in touch, and we set up an audit. <!-- .element: class="fragment" -->

Ryan at Calif, familiar with PHP, leveraging LLMs, begins his audit work. <!-- .element: class="fragment" -->

---

### Timeline

<ul>
<li class="fragment"><strong>July 30</strong><br/> Calif audits PHP under OpenAI's "Patch the Planet".</li>
<li class="fragment"><strong>August 11</strong><br /> Calif reports an unconditional RCE.</li>
<li class="fragment">OpenAI shares more related findings. Triage begins.</li>
<li class="fragment"><strong>August 24</strong><br/>Wiz reports new vectors for the same underlying issue.</li>
</ul>

---

## Inside PHP2Shell

<div style="text-align: center">From `longjmp()` to RCE</div>

Nora Dossche <!-- .element: style="text-align: center" -->

---

### The PHP lifecycle

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="PHP worker lifecycle: globals outlive requests, the request heap is reused, and memory_limit caps how much of it one request may use">
  <text class="cap l" x="30" y="22">one PHP worker (process or thread)</text>
  <rect class="box" x="30" y="60" width="170" height="120" rx="14"/>
  <text x="115" y="102">startup</text>
  <text class="mono sm" x="115" y="145">MINIT</text>
  <rect class="group" x="230" y="50" width="500" height="140" rx="20"/>
  <rect class="box" x="245" y="70" width="145" height="100" rx="12"/>
  <text x="317" y="102">start</text><text class="mono sm" x="317" y="142">RINIT</text>
  <rect class="box" x="407" y="70" width="145" height="100" rx="12"/>
  <text x="479" y="102">run</text><text class="mono sm" x="479" y="142">script</text>
  <rect class="box" x="569" y="70" width="145" height="100" rx="12"/>
  <text x="641" y="102">end</text><text class="mono sm" x="641" y="142">RSHUTDOWN</text>
  <text class="cap" x="480" y="218">request 1</text>
  <rect class="group" x="760" y="50" width="500" height="140" rx="20"/>
  <rect class="box" x="775" y="70" width="145" height="100" rx="12"/>
  <text x="847" y="102">start</text><text class="mono sm" x="847" y="142">RINIT</text>
  <rect class="box" x="937" y="70" width="145" height="100" rx="12"/>
  <text x="1009" y="102">run</text><text class="mono sm" x="1009" y="142">script</text>
  <rect class="box" x="1099" y="70" width="145" height="100" rx="12"/>
  <text x="1171" y="102">end</text><text class="mono sm" x="1171" y="142">RSHUTDOWN</text>
  <text class="cap" x="1010" y="218">request 2</text>
  <text class="big" x="1305" y="120">…</text>
  <rect class="box" x="1350" y="60" width="220" height="120" rx="14"/>
  <text x="1460" y="102">shutdown</text>
  <text class="mono sm" x="1460" y="145">MSHUTDOWN</text>
  <g class="fragment" data-fragment-index="1">
    <rect class="band" x="30" y="250" width="1540" height="150" rx="24"/>
    <text class="cap l" x="55" y="282">globals: live as long as the worker</text>
    <rect class="box" x="60" y="315" width="320" height="65" rx="12"/>
    <text x="220" y="347"><tspan class="mono">EG(…)</tspan> engine</text>
    <rect class="box" x="420" y="315" width="320" height="65" rx="12"/>
    <text x="580" y="347"><tspan class="mono">PG(…)</tspan> runtime</text>
    <rect class="box" x="780" y="315" width="320" height="65" rx="12"/>
    <text x="940" y="347"><tspan class="mono">SG(…)</tspan> server</text>
    <rect class="box" x="1140" y="315" width="320" height="65" rx="12"/>
    <text x="1300" y="347"><tspan class="mono">PS(id)</tspan> session</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <rect class="band" x="30" y="450" width="1540" height="235" rx="24"/>
    <text class="cap l" x="55" y="482">request heap: <tspan class="mono">emalloc()</tspan></text>
    <rect class="cell" x="90"   y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="194"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="298"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="402"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="506"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="610"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="714"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="818"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="922"  y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="1026" y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="1130" y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="1234" y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="1338" y="520" width="90" height="90" rx="10"/>
    <rect class="cell" x="1442" y="520" width="90" height="90" rx="10"/>
    <text class="cap" x="800" y="650">freed in bulk when the request ends · reused by the next one · not zeroed</text>
  </g>
  <g class="fragment" data-fragment-index="3">
    <rect class="used" x="90" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="194" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="298" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="402" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="506" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="610" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="714" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="818" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="922" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="1026" y="520" width="90" height="90" rx="10"/>
    <rect class="used" x="1130" y="520" width="90" height="90" rx="10"/>
    <rect class="stale" x="1234" y="520" width="90" height="90" rx="10"/>
    <rect class="stale" x="1338" y="520" width="90" height="90" rx="10"/>
    <rect class="stale" x="1442" y="520" width="90" height="90" rx="10"/>
    <path class="line hot-l" d="M1227,505 L1227,625" stroke-dasharray="10 8"/>
    <text class="mono sm hot-t" x="1227" y="490">memory_limit</text>
  </g>
</svg>

---

### Running out of memory

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="OOM: emalloc fails, zend_bailout longjmps back to zend_try, skipping all frames in between">
  <defs>
    <marker id="nd-oom-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8892BF"/></marker>
    <marker id="nd-oom-ah-hot" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="3" markerHeight="3" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#FF9B54"/></marker>
  </defs>
  <text class="cap l" x="60" y="30">call stack</text>
  <rect class="box" x="60" y="70" width="760" height="80" rx="12"/>
  <text class="l" x="85" y="110">request startup</text>
  <text class="mono sm r" x="800" y="110">zend_try { /* setjmp() */</text>
  <g class="fragment" data-fragment-index="1">
    <rect class="box" x="110" y="170" width="760" height="80" rx="12"/>
    <text class="l" x="135" y="210">parse request body</text>
    <text class="mono sm r" x="850" y="210">rfc1867_post_handler()</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <rect class="box" x="160" y="270" width="760" height="80" rx="12"/>
    <text class="l" x="185" y="310">register variable</text>
    <text class="mono sm r" x="900" y="310">php_register_variable_ex()</text>
  </g>
  <g class="fragment" data-fragment-index="3">
    <rect class="box" x="210" y="370" width="760" height="80" rx="12"/>
    <text class="l" x="235" y="410">insert into array</text>
    <text class="mono sm r" x="950" y="410">zend_hash_update()</text>
  </g>
  <g class="fragment" data-fragment-index="4">
    <rect class="box" x="260" y="470" width="760" height="80" rx="12"/>
    <text class="l" x="285" y="510">allocate</text>
    <text class="mono sm r" x="1000" y="510">emalloc()</text>
  </g>
  <g class="fragment" data-fragment-index="5">
    <rect class="hl" x="260" y="470" width="760" height="80" rx="12"/>
    <path class="line hot-l" d="M1020,510 L1092,510" marker-end="url(#nd-oom-ah-hot)"/>
    <text class="hot-t sm" x="1310" y="440">memory_limit exceeded</text>
    <rect class="box" x="1100" y="470" width="420" height="80" rx="12"/>
    <text class="mono sm" x="1310" y="510">zend_error(E_ERROR, …)</text>
  </g>
  <g class="fragment" data-fragment-index="6">
    <path class="line" d="M1310,550 L1310,612" marker-end="url(#nd-oom-ah)"/>
    <rect class="box" x="1100" y="620" width="420" height="80" rx="12"/>
    <text class="mono sm" x="1310" y="660">zend_bailout()</text>
  </g>
  <g class="fragment" data-fragment-index="7">
    <path class="line hot-l fat" d="M1520,660 C1620,350 1350,60 832,105" marker-end="url(#nd-oom-ah-hot)"/>
    <text class="hot-t b mono big" x="1230" y="230">longjmp()</text>
    <rect class="hl" x="60" y="70" width="760" height="80" rx="12"/>
  </g>
  <g class="fragment" data-fragment-index="8">
    <rect class="dim" x="105" y="165" width="920" height="390"/>
    <text class="hot-t b l" x="1000" y="330">✗ never finish</text>
  </g>
  <g class="fragment" data-fragment-index="9">
    <rect class="box" x="60" y="600" width="960" height="150" rx="14"/>
    <rect class="hl" x="60" y="600" width="960" height="150" rx="14"/>
    <text class="b" x="540" y="645">request shutdown</text>
    <text class="sm" x="540" y="705">destroys everything reachable, including half-built state</text>
  </g>
</svg>

---

### Interrupted halfway

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="A packed array is extended to 8 slots and nNumUsed is set up front; OOM while filling slot 5 leaves slots 5 to 7 holding leftover heap bytes, which shutdown destroys as zvals">
  <defs>
    <marker id="nd-ht-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8892BF"/></marker>
  </defs>
  <rect class="box" x="60" y="60" width="280" height="190" rx="14"/>
  <text class="b" x="200" y="100">packed array</text>
  <g class="fragment fade-out" data-fragment-index="1"><text class="mono sm" x="200" y="160">nTableSize = 4</text></g>
  <g class="fragment" data-fragment-index="1"><text class="mono sm" x="200" y="160">nTableSize = 8</text></g>
  <g class="fragment fade-out" data-fragment-index="2"><text class="mono sm" x="200" y="205">nNumUsed = 4</text></g>
  <g class="fragment" data-fragment-index="2"><text class="mono sm hot-t" x="200" y="205">nNumUsed = 8</text></g>
  <path class="line" d="M340,155 L490,155" marker-end="url(#nd-ht-ah)"/>
  <text class="cap mono" style="font-size:24px" x="413" y="125">arPacked</text>
  <rect class="used" x="500" y="100" width="120" height="110" rx="12"/><text class="dark-t mono" x="560" y="155">zval</text>
    <rect class="used" x="632" y="100" width="120" height="110" rx="12"/><text class="dark-t mono" x="692" y="155">zval</text>
    <rect class="used" x="764" y="100" width="120" height="110" rx="12"/><text class="dark-t mono" x="824" y="155">zval</text>
    <rect class="used" x="896" y="100" width="120" height="110" rx="12"/><text class="dark-t mono" x="956" y="155">zval</text>
  <g class="fragment" data-fragment-index="1">
    <rect class="cell" x="1028" y="100" width="120" height="110" rx="12"/><text class="dim-t mono" x="1088" y="155">?</text>
    <rect class="cell" x="1160" y="100" width="120" height="110" rx="12"/><text class="dim-t mono" x="1220" y="155">?</text>
    <rect class="cell" x="1292" y="100" width="120" height="110" rx="12"/><text class="dim-t mono" x="1352" y="155">?</text>
    <rect class="cell" x="1424" y="100" width="120" height="110" rx="12"/><text class="dim-t mono" x="1484" y="155">?</text>
    <rect class="group" x="492" y="90" width="1060" height="130" rx="16"/>
  </g>
  <g class="fragment current-visible" data-fragment-index="1"><text class="cap" x="1022" y="255">grown to 8 slots: new memory, not zeroed</text></g>
  <g class="fragment current-visible" data-fragment-index="2"><text class="hot-t" x="1022" y="255">all 8 claimed before they are written</text></g>
  <g class="fragment" data-fragment-index="3">
    <rect class="used" x="1028" y="100" width="120" height="110" rx="12"/><text class="dark-t mono" x="1088" y="155">str</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="3"><text class="cap" x="1022" y="255"><tspan class="mono">i = 4</tspan>: string allocated, stored in slot 4</text></g>
  <g class="fragment" data-fragment-index="4"><rect class="hl" x="1160" y="100" width="120" height="110" rx="12"/></g>
  <g class="fragment current-visible" data-fragment-index="4"><text class="hot-t b" x="1022" y="255"><tspan class="mono">i = 5</tspan>: OOM while allocating for slot 5: <tspan class="mono">longjmp()</tspan></text></g>
  <g class="fragment current-visible" data-fragment-index="5"><text class="hot-t" x="1022" y="255">request shutdown destroys all <tspan class="mono">nNumUsed</tspan> slots</text></g>
  <g class="fragment" data-fragment-index="6">
    <rect class="stale" x="1160" y="100" width="120" height="110" rx="12"/>
    <rect class="stale" x="1292" y="100" width="120" height="110" rx="12"/>
    <rect class="stale" x="1424" y="100" width="120" height="110" rx="12"/>
    <rect class="hot" x="1160" y="100" width="120" height="110" rx="12"/><text class="dark-t mono" x="1220" y="155">???</text>
    <text class="hot-t b" x="1022" y="255">slots 5–7: leftover heap bytes, read as zvals</text>
  </g>
  <rect class="codebg" x="60" y="300" width="1480" height="255" rx="14"/>
  <g class="fragment current-visible" data-fragment-index="1"><rect class="codehl" x="70" y="318" width="1460" height="44" rx="6"/></g>
  <g class="fragment current-visible" data-fragment-index="2"><rect class="codehl" x="70" y="364" width="1460" height="44" rx="6"/></g>
  <g class="fragment current-visible" data-fragment-index="3"><rect class="codehl" x="70" y="456" width="1460" height="90" rx="6"/></g>
  <g class="fragment current-visible" data-fragment-index="4"><rect class="codehl" x="70" y="456" width="1460" height="44" rx="6"/></g>
  <text class="mono l" x="90" y="340">zend_hash_extend(ht, 8, /* packed */ true);</text>
  <text class="mono l cap" x="1000" y="340">// 8 slots, not zeroed</text>
  <text class="mono l" x="90" y="386">ht-&gt;nNumUsed = 8;</text>
  <text class="mono l cap" x="1000" y="386">// claim them up front</text>
  <text class="mono l" x="90" y="432">for (i = 4; i &lt; 8; i++) {</text>
  <text class="mono l" x="90" y="478">    zend_string *s = zend_string_alloc(len, 0);</text>
  <text class="mono l cap" x="1000" y="478">// emalloc: OOM at i = 5</text>
  <text class="mono l" x="90" y="524">    ZVAL_STR(&amp;ht-&gt;arPacked[i], s); }</text>
  <text class="cap sm r" x="1520" y="524">simplified</text>
  <g class="fragment" data-fragment-index="5">
    <text class="cap sm l" x="60" y="590">later: request shutdown</text>
    <rect class="codebg" x="60" y="615" width="1480" height="140" rx="14"/>
    <text class="mono l" x="90" y="657">for (i = 0; i &lt; ht-&gt;nNumUsed; i++)</text>
    <text class="mono l cap" x="1000" y="657">// trusts nNumUsed = 8</text>
    <text class="mono l" x="90" y="705">    zval_ptr_dtor(&amp;ht-&gt;arPacked[i]);</text>
    <text class="mono l cap" x="1000" y="705">// i = 5: leftover bytes</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="5"><rect class="codehl" x="70" y="635" width="1460" height="44" rx="6"/></g>
  <g class="fragment" data-fragment-index="6"><rect class="codehl" x="70" y="683" width="1460" height="44" rx="6"/></g>
</svg>

---

### Heap spraying

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="Attacker fills the heap, the request ends and the memory is freed without being zeroed, the next request's grown array reuses it, and the never-written slots hold a fake zval">
  <rect class="band" x="30" y="20" width="1540" height="270" rx="24"/>
  <text class="cap l" x="55" y="50">request heap: <tspan class="mono">emalloc()</tspan></text>
  <rect class="cell" x="90" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="194" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="298" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="402" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="506" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="610" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="714" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="818" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="922" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="1026" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="1130" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="1234" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="1338" y="85" width="90" height="90" rx="10"/>
  <rect class="cell" x="1442" y="85" width="90" height="90" rx="10"/>
  <g class="fragment" data-fragment-index="1">
    <rect class="hot" x="194" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="298" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="402" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="506" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="610" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="714" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="818" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="922" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="1026" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="1130" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="1234" y="85" width="90" height="90" rx="10"/>
    <rect class="hot" x="1338" y="85" width="90" height="90" rx="10"/>
    <rect class="pill" x="201" y="112" width="180" height="36" rx="18"/><text class="hot-t b sm" x="291" y="130">attacker data</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="1"><text class="cap" x="800" y="235">request body: attacker-chosen bytes all over the heap</text></g>
  <g class="fragment" data-fragment-index="2">
    <rect x="187" y="80" width="1248" height="100" fill="#191919"/>
    <rect class="stale" x="194" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="298" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="402" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="506" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="610" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="714" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="818" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="922" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="1026" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="1130" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="1234" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="1338" y="85" width="90" height="90" rx="10"/>
    <rect class="pill" x="201" y="112" width="180" height="36" rx="18"/><text class="hot-t b sm" x="291" y="130">freed</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="2"><text class="cap" x="800" y="235">request ends: freed in bulk, bytes left as they were</text></g>
  <g class="fragment" data-fragment-index="3">
    <rect x="395" y="80" width="830" height="100" fill="#191919"/>
    <rect class="used" x="402" y="85" width="90" height="90" rx="10"/><text class="dark-t mono sm" x="447" y="130">zval</text>
    <rect class="used" x="506" y="85" width="90" height="90" rx="10"/><text class="dark-t mono sm" x="551" y="130">zval</text>
    <rect class="used" x="610" y="85" width="90" height="90" rx="10"/><text class="dark-t mono sm" x="655" y="130">zval</text>
    <rect class="used" x="714" y="85" width="90" height="90" rx="10"/><text class="dark-t mono sm" x="759" y="130">zval</text>
    <rect class="used" x="818" y="85" width="90" height="90" rx="10"/><text class="dark-t mono sm" x="863" y="130">zval</text>
    <rect class="stale" x="922" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="1026" y="85" width="90" height="90" rx="10"/>
    <rect class="stale" x="1130" y="85" width="90" height="90" rx="10"/>
    <rect class="group" x="394" y="75" width="830" height="110" rx="14"/>
    <text class="cap sm" x="809" y="50"><tspan class="mono">arPacked</tspan>: 8 slots, reuses that memory</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="3"><text class="cap" x="800" y="235">next request: its grown array lands on that memory · slots 0–4 written</text></g>
  <g class="fragment" data-fragment-index="4">
    <rect class="hl" x="914" y="75" width="314" height="110" rx="14" stroke-dasharray="12 8"/>
  </g>
  <g class="fragment current-visible" data-fragment-index="4"><text class="cap" x="800" y="235">slots 5–7, never written: still the attacker's bytes</text></g>
  <g class="fragment" data-fragment-index="5">
    <rect class="hl" x="922" y="85" width="90" height="90" rx="10"/>
    <path class="zoom" d="M922,180 L160,420"/>
    <path class="zoom" d="M1012,180 L1440,420"/>
    <text class="cap sm" x="480" y="395">value · 8 bytes</text>
    <text class="cap sm" x="960" y="395">type_info</text>
    <text class="cap sm" x="1280" y="395">u2</text>
    <rect class="hot" x="160" y="420" width="640" height="110" rx="10"/>
    <text class="dark-t mono" x="480" y="475">0x4141414141414141</text>
    <rect class="hot" x="800" y="420" width="320" height="110" rx="10"/>
    <text class="dark-t mono" x="960" y="475">IS_OBJECT</text>
    <rect class="cell" x="1120" y="420" width="320" height="110" rx="10"/>
    <text class="mono dim-t" x="1280" y="475">…</text>
    <text class="hot-t b" x="800" y="600">a fake zval: the attacker picks the type and the pointer</text>
    <text class="cap sm" x="800" y="660">size-class bins, reused LIFO, never zeroed → layout is predictable</text>
  </g>
</svg>

---

### Destroying a fake zval

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="zval_ptr_dtor on a fake zval: refcount decrement at a chosen address, then a call through a chosen function pointer">
  <defs>
    <marker id="nd-dt-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#FF9B54"/></marker>
  </defs>
  <text class="cap l" x="60" y="215">fake zval</text>
  <rect class="hot" x="60" y="250" width="440" height="80" rx="10"/>
  <text class="dark-t mono sm" x="280" y="290">pointer of choice</text>
  <rect class="hot" x="500" y="250" width="220" height="80" rx="10"/>
  <text class="dark-t mono sm" x="610" y="290">IS_OBJECT</text>
  <rect class="cell" x="720" y="250" width="140" height="80" rx="10"/>
  <text class="dim-t mono sm" x="790" y="290">…</text>
  <g class="fragment current-visible" data-fragment-index="1"><rect class="hl" x="500" y="250" width="220" height="80" rx="10"/></g>
  <g class="fragment" data-fragment-index="2">
    <path class="line hot-l" d="M300,245 L988,105" marker-end="url(#nd-dt-ah)"/>
    <text class="cap l" x="1000" y="40">memory the attacker chose</text>
    <rect class="box" x="1000" y="70" width="300" height="60" rx="8"/><text class="mono sm" x="1150" y="100">refcount</text>
    <rect class="box" x="1000" y="135" width="300" height="60" rx="8"/><text class="mono sm" x="1150" y="165">type info</text>
    <rect class="box" x="1000" y="200" width="300" height="50" rx="8"/><text class="mono sm" x="1150" y="225">…</text>
    <rect class="box" x="1000" y="255" width="300" height="60" rx="8"/><text class="mono sm" x="1150" y="285">handlers</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="2">
    <rect class="hl" x="1000" y="70" width="300" height="60" rx="8"/>
    <text class="hot-t b" x="800" y="390">refcount − 1: a decrement at an address you choose</text>
  </g>
  <g class="fragment" data-fragment-index="3">
    <rect class="hl" x="1000" y="255" width="300" height="60" rx="8"/>
    <path class="line hot-l" d="M1300,285 L1352,245" marker-end="url(#nd-dt-ah)"/>
    <text class="cap" x="1460" y="125">handler table</text>
    <rect class="box" x="1360" y="150" width="200" height="60" rx="8"/><text class="mono sm" x="1460" y="180">…</text>
    <rect class="hot" x="1360" y="215" width="200" height="60" rx="8"/><text class="dark-t mono sm" x="1460" y="245">free_obj</text>
    <rect class="box" x="1360" y="280" width="200" height="50" rx="8"/><text class="mono sm" x="1460" y="305">…</text>
    <text class="hot-t b" x="800" y="390">refcount hits 0: a call through a pointer you choose</text>
  </g>
  <rect class="codebg" x="60" y="430" width="1480" height="330" rx="14"/>
  <g class="fragment current-visible" data-fragment-index="1"><rect class="codehl" x="70" y="516" width="1460" height="44" rx="6"/></g>
  <g class="fragment current-visible" data-fragment-index="2"><rect class="codehl" x="70" y="564" width="1460" height="92" rx="6"/></g>
  <g class="fragment" data-fragment-index="3"><rect class="codehl" x="70" y="660" width="1460" height="44" rx="6"/></g>
  <text class="mono l cap" x="90" y="490">/* zval_ptr_dtor(zv), simplified */</text>
  <text class="mono l" x="90" y="538">if (Z_REFCOUNTED_P(zv)) {</text>
  <text class="mono l cap" x="920" y="538">// the type says so</text>
  <text class="mono l" x="90" y="586">    ref = Z_COUNTED_P(zv);</text>
  <text class="mono l cap" x="920" y="586">// the pointer</text>
  <text class="mono l" x="90" y="634">    if (GC_DELREF(ref) == 0)</text>
  <text class="mono l cap" x="920" y="634">// decrement *ref</text>
  <text class="mono l" x="90" y="682">        rc_dtor_func(ref);</text>
  <text class="mono l cap" x="920" y="682">// calls handlers-&gt;free_obj()</text>
  <text class="mono l" x="90" y="730">}</text>
</svg>

---

### Putting it together

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="Simplified mod_php exploit over three requests: stale pointer, address leak via session cookie, fake zval for code execution">
  <defs>
    <marker id="nd-ex-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8892BF"/></marker>
    <marker id="nd-ex-ah-hot" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="3" markerHeight="3" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#FF9B54"/></marker>
  </defs>
  <g>
    <rect class="card" x="40" y="30" width="480" height="610" rx="28"/>
    <text class="b" x="280" y="75">request 1</text>
    <rect class="box" x="70" y="110" width="420" height="120" rx="12"/>
    <text class="md" x="280" y="152">memory_limit hit</text><text class="md" x="280" y="190">during startup</text>
    <path class="line" d="M280,230 L280,262" marker-end="url(#nd-ex-ah)"/>
    <rect class="box" x="70" y="270" width="420" height="120" rx="12"/>
    <text class="md" x="280" y="312"><tspan class="mono">longjmp()</tspan>: request</text><text class="md" x="280" y="350">heap freed</text>
    <path class="line" d="M280,390 L280,422" marker-end="url(#nd-ex-ah)"/>
    <rect class="hot" x="70" y="430" width="420" height="120" rx="12"/>
    <text class="dark-t md" x="280" y="472"><tspan class="mono">PS(id)</tspan> still points</text><text class="dark-t md" x="280" y="510">into freed memory</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <path class="line hot-l" d="M522,335 L552,335" marker-end="url(#nd-ex-ah-hot)"/>
    <rect class="card" x="560" y="30" width="480" height="610" rx="28"/>
    <text class="b" x="800" y="75">request 2</text>
    <rect class="box" x="590" y="110" width="420" height="120" rx="12"/>
    <text class="md" x="800" y="152">attacker data</text><text class="md" x="800" y="190">refills that memory</text>
    <path class="line" d="M800,230 L800,262" marker-end="url(#nd-ex-ah)"/>
    <rect class="box" x="590" y="270" width="420" height="120" rx="12"/>
    <text class="mono md" x="800" y="312">Set-Cookie:</text><text class="mono md" x="800" y="350">PHPSESSID=&lt;stale bytes&gt;</text>
    <path class="line" d="M800,390 L800,422" marker-end="url(#nd-ex-ah)"/>
    <rect class="hot" x="590" y="430" width="420" height="120" rx="12"/>
    <text class="dark-t md" x="800" y="472">heap addresses leak</text><text class="dark-t md" x="800" y="510">→ ASLR defeated</text>
  </g>
  <g class="fragment" data-fragment-index="3">
    <path class="line hot-l" d="M1042,335 L1072,335" marker-end="url(#nd-ex-ah-hot)"/>
    <rect class="card" x="1080" y="30" width="480" height="610" rx="28"/>
    <text class="b" x="1320" y="75">request 3 …</text>
    <rect class="box" x="1110" y="110" width="420" height="120" rx="12"/>
    <text class="md" x="1320" y="152">spray a fake zval</text><text class="md" x="1320" y="190">at a leaked address</text>
    <path class="line" d="M1320,230 L1320,262" marker-end="url(#nd-ex-ah)"/>
    <rect class="box" x="1110" y="270" width="420" height="120" rx="12"/>
    <text class="md" x="1320" y="312">OOM mid-fill</text><text class="md" x="1320" y="350">shutdown destroys it</text>
    <path class="line" d="M1320,390 L1320,422" marker-end="url(#nd-ex-ah)"/>
    <rect class="hot" x="1110" y="430" width="420" height="120" rx="12"/>
    <text class="dark-t md" x="1320" y="472">refcount − 1 there</text><text class="dark-t md" x="1320" y="510">→ … → code execution</text>
  </g>
  <text class="cap sm" x="800" y="700">simplified, mod_php · full chain: calif.io/php2shell</text>
</svg>

---

### Easy fix: skip shutdown?!

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="Keeping longjmp but skipping shutdown avoids touching half-built state, but leaks memory and resources, leading to DoS">
  <defs>
    <marker id="nd-a1-ah-hot" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="3" markerHeight="3" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#FF9B54"/></marker>
  </defs>
  <rect class="box" x="60"  y="40"  width="560" height="64" rx="10"/><text class="mono sm" x="340" y="72">zend_try { … }</text>
  <rect class="box" x="100" y="120" width="560" height="64" rx="10"/><text class="mono sm" x="380" y="152">rfc1867_post_handler()</text>
  <rect class="box" x="140" y="200" width="560" height="64" rx="10"/><text class="mono sm" x="420" y="232">php_register_variable_ex()</text>
  <rect class="box" x="180" y="280" width="560" height="64" rx="10"/><text class="mono sm" x="460" y="312">zend_hash_update()</text>
  <rect class="box" x="220" y="360" width="560" height="64" rx="10"/><text class="mono sm" x="500" y="392">emalloc()</text>
  <rect class="dim" x="95" y="115" width="700" height="314"/>
  <rect class="hl" x="220" y="360" width="560" height="64" rx="10"/>
  <path class="line hot-l fat" d="M785,392 C980,330 920,50 630,72" marker-end="url(#nd-a1-ah-hot)"/>
  <text class="hot-t b mono l" x="960" y="230">longjmp()</text>
  <rect class="box" x="1150" y="40" width="400" height="100" rx="12"/>
  <text x="1350" y="90">request shutdown</text>
  <g class="fragment" data-fragment-index="1">
    <rect class="dim" x="1145" y="35" width="410" height="110" rx="12"/>
    <rect class="hl" x="1150" y="40" width="400" height="100" rx="12" stroke-dasharray="14 10"/>
    <text class="hot-t b" x="1350" y="185">✗ skipped</text>
    <text class="sm" x="1350" y="230">half-built state is never touched</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <rect class="band" x="30" y="470" width="1540" height="290" rx="24"/>
    <text class="cap l" x="55" y="500">one worker, many requests</text>
    <rect class="hot" x="120" y="645" width="140" height="50" rx="8"/>
    <rect class="hot" x="320" y="595" width="140" height="100" rx="8"/>
    <rect class="hot" x="520" y="545" width="140" height="150" rx="8"/>
    <rect class="hot" x="720" y="495" width="140" height="200" rx="8"/>
    <text class="cap sm" x="190" y="722">req 1</text><text class="cap sm" x="390" y="722">req 2</text>
    <text class="cap sm" x="590" y="722">req 3</text><text class="cap sm" x="790" y="722">…</text>
    <text class="l" x="1000" y="560">leaked <tspan class="b">system</tspan> memory, file handles,</text>
    <text class="l" x="1000" y="605">locks, connections, …</text>
    <text class="hot-t b l" x="1000" y="680">→ worker runs dry: DoS</text>
  </g>
</svg>

---

### Alternative: just kill the process?!

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="Exiting on OOM lets the OS clean up; fine for NTS, kills every request in ZTS, and even in NTS skips the graceful shutdown that releases external resources">
  <defs>
    <marker id="nd-ex2-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8892BF"/></marker>
  </defs>
  <rect class="box" x="60" y="40" width="330" height="100" rx="12"/>
  <text class="mono sm" x="225" y="72">memory_limit</text><text class="sm" x="225" y="110">exceeded</text>
  <path class="line" d="M390,90 L442,90" marker-end="url(#nd-ex2-ah)"/>
  <rect class="box" x="450" y="40" width="330" height="100" rx="12"/>
  <rect class="hl" x="450" y="40" width="330" height="100" rx="12"/>
  <text class="mono" x="615" y="90">_exit()</text>
  <path class="line" d="M780,90 L832,90" marker-end="url(#nd-ex2-ah)"/>
  <rect class="box" x="840" y="40" width="720" height="100" rx="12"/>
  <text class="sm" x="1200" y="72">the OS reclaims memory, file descriptors</text><text class="sm" x="1200" y="110">no half-built state is ever read</text>
  <g class="fragment" data-fragment-index="1">
    <rect class="card" x="40" y="180" width="740" height="330" rx="28"/>
    <text class="cap l" x="70" y="220">NTS · one request per process</text>
    <text class="cap sm l" x="70" y="255">PHP-FPM, prefork Apache, CLI</text>
    <rect class="hot" x="80" y="290" width="660" height="80" rx="12"/><text class="dark-t sm" x="410" y="330">attacker request</text>
    <text class="b" x="410" y="440">✓ only this request dies</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <rect class="card" x="820" y="180" width="740" height="330" rx="28"/>
    <text class="cap l" x="850" y="220">ZTS · threads share one process</text>
    <text class="cap sm l" x="850" y="255">FrankenPHP, threaded Apache</text>
    <rect class="hot" x="860" y="285" width="320" height="65" rx="12"/><text class="dark-t sm" x="1020" y="317">attacker request</text>
    <rect class="box" x="1200" y="285" width="320" height="65" rx="12"/><text class="sm" x="1360" y="317">request</text>
    <rect class="box" x="860" y="365" width="320" height="65" rx="12"/><text class="sm" x="1020" y="397">request</text>
    <rect class="box" x="1200" y="365" width="320" height="65" rx="12"/><text class="sm" x="1360" y="397">request</text>
    <text class="hot-t b" x="1190" y="470">✗ every request dies</text>
  </g>
  <g class="fragment" data-fragment-index="3">
    <rect class="band" x="30" y="545" width="1540" height="180" rx="24"/>
    <text class="cap l" x="55" y="577">even in NTS: graceful shutdown often necessary</text>
    <rect class="box" x="55"   y="610" width="355" height="80" rx="12"/><text class="sm" x="232"  y="650">uploaded temp files</text>
    <rect class="box" x="430"  y="610" width="355" height="80" rx="12"/><text class="sm" x="607"  y="650">lock files, remote locks</text>
    <rect class="box" x="805"  y="610" width="355" height="80" rx="12"/><text class="sm" x="982"  y="650">unflushed logs, output</text>
    <rect class="box" x="1180" y="610" width="365" height="80" rx="12"/><text class="sm" x="1362" y="650">shutdown functions</text>
  </g>
  <g class="fragment" data-fragment-index="4">
    <text class="hot-t b" x="800" y="755">don't jump, don't kill the process: unwind to a normal shutdown</text>
  </g>
</svg>

---

### The actual fix

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="Soft memory_limit defers the error to the next VM interrupt check and unwinds normally; a hard limit kills the process">
  <text class="cap l" x="60" y="40">request memory</text>
  <rect class="box" x="60" y="70" width="1000" height="80" rx="10"/>
  <text x="560" y="110">normal</text>
  <rect class="stale" x="1060" y="70" width="300" height="80"/>
  <text class="hot-t b" x="1210" y="110">+100 %</text>
  <rect class="hot" x="1360" y="70" width="180" height="80" rx="10"/>
  <text class="dark-t mono" x="1450" y="110">_exit()</text>
  <text class="mono sm" x="1060" y="185">memory_limit</text>
  <text class="mono sm" x="1360" y="185">hard limit</text>
  <g class="fragment" data-fragment-index="1">
    <text class="cap l" x="60" y="290">over <tspan class="mono">memory_limit</tspan></text>
    <rect class="box" x="60"   y="320" width="460" height="120" rx="12"/>
    <text class="sm" x="290" y="360">note it,</text><text class="sm" x="290" y="400">keep running</text>
    <path class="line" d="M520,380 L562,380" marker-end="url(#nd-fx-ah)"/>
    <rect class="box" x="570"  y="320" width="460" height="120" rx="12"/>
    <text class="sm" x="800" y="360">next VM interrupt check</text><text class="sm" x="800" y="400">like <tspan class="mono">max_execution_time</tspan></text>
    <path class="line" d="M1030,380 L1072,380" marker-end="url(#nd-fx-ah)"/>
    <rect class="box" x="1080" y="320" width="460" height="120" rx="12"/>
    <rect class="hl"  x="1080" y="320" width="460" height="120" rx="12"/>
    <text class="mono sm" x="1310" y="360">UnwindExit</text><text class="sm" x="1310" y="400">like PHP's <tspan class="mono">exit()</tspan></text>
    <text class="b" x="800" y="500">every frame finishes, shutdown runs on consistent state</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <text class="hot-t sm" x="800" y="620">memory keeps growing unbounded?</text>
    <text class="hot-t sm" x="800" y="665">hard limit (default: 2 × <tspan class="mono">memory_limit</tspan>, configurable): <tspan class="mono">_exit()</tspan> the process</text>
  </g>
  <defs>
    <marker id="nd-fx-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8892BF"/></marker>
  </defs>
</svg>

---

### ZTS and the hard limit

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="In ZTS, exit() at the hard limit kills every thread's request; fallible allocations on request-input paths avoid reaching it">
  <defs>
    <marker id="nd-zts-ah" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#8892BF"/></marker>
    <marker id="nd-zts-ah-hot" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="4" markerHeight="4" orient="auto"><path d="M0,0 L10,5 L0,10 z" fill="#FF9B54"/></marker>
  </defs>
  <rect class="band" x="40" y="40" width="1520" height="450" rx="24"/>
  <text class="cap l" x="65" y="72">one PHP process, ZTS (e.g. FrankenPHP, threaded Apache)</text>
  <text class="cap sm l" x="70" y="145">thread 1</text>
  <text class="cap sm l" x="70" y="235">thread 2</text>
  <text class="cap sm l" x="70" y="325">thread 3</text>
  <text class="cap sm l" x="70" y="415">thread 4</text>
  <rect class="hot" x="220" y="110" width="380" height="70" rx="12"/><text class="dark-t sm" x="410" y="145">attacker request</text>
  <rect class="box" x="260" y="200" width="500" height="70" rx="12"/><text class="sm" x="510" y="235">request</text>
  <rect class="box" x="820" y="200" width="400" height="70" rx="12"/><text class="sm" x="1020" y="235">request</text>
  <rect class="box" x="220" y="290" width="700" height="70" rx="12"/><text class="sm" x="570" y="325">request</text>
  <rect class="box" x="400" y="380" width="450" height="70" rx="12"/><text class="sm" x="625" y="415">request</text>
  <rect class="box" x="900" y="380" width="500" height="70" rx="12"/><text class="sm" x="1150" y="415">request</text>
  <g class="fragment" data-fragment-index="1">
    <path class="line hot-l" d="M600,145 L692,145" marker-end="url(#nd-zts-ah-hot)"/>
    <rect class="hot" x="700" y="110" width="420" height="70" rx="12"/><text class="dark-t sm" x="910" y="145">hard limit → <tspan class="mono">_exit()</tspan></text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <rect class="dim" x="45" y="95" width="1510" height="390"/>
    <text class="hot-t b big" x="800" y="525">whole process exits: every request dies</text>
  </g>
  <g class="fragment" data-fragment-index="3" transform="translate(0,25)">
    <rect class="box" x="60" y="560" width="460" height="130" rx="12"/>
    <text class="mono sm" x="290" y="605">str_repeat(), …</text><text class="sm" x="290" y="650">fed with request input</text>
    <path class="line" d="M520,625 L562,625" marker-end="url(#nd-zts-ah)"/>
    <rect class="box" x="570" y="560" width="460" height="130" rx="12"/>
    <text class="sm" x="800" y="605">fallible allocation</text><text class="sm" x="800" y="650">fails, returns an error</text>
    <path class="line" d="M1030,625 L1072,625" marker-end="url(#nd-zts-ah)"/>
    <rect class="box" x="1080" y="560" width="460" height="130" rx="12"/>
    <rect class="hl"  x="1080" y="560" width="460" height="130" rx="12"/>
    <text class="sm" x="1310" y="605">normal error,</text><text class="sm" x="1310" y="650">only this request</text>
    <text class="cap sm" x="800" y="740">audited: common paths where request input reaches the standard library</text>
  </g>
</svg>

---

### Stale global state

<svg class="nd" viewBox="0 0 1600 780" role="img" aria-label="OOM during request startup leaves request globals half-initialized; fix: reset them consistently at init and teardown">
  <rect class="group" x="280" y="30" width="1040" height="140" rx="20"/>
  <rect class="box" x="300" y="50" width="320" height="100" rx="12"/>
  <text x="460" y="82">start</text><text class="mono sm" x="460" y="122">RINIT</text>
  <rect class="box" x="640" y="50" width="320" height="100" rx="12"/>
  <text x="800" y="82">run</text><text class="mono sm" x="800" y="122">script</text>
  <rect class="box" x="980" y="50" width="320" height="100" rx="12"/>
  <text x="1140" y="82">end</text><text class="mono sm" x="1140" y="122">RSHUTDOWN</text>
  <rect class="band" x="30" y="230" width="1540" height="290" rx="24"/>
  <text class="cap l" x="55" y="262">request globals</text>
  <rect class="box" x="80"   y="300" width="440" height="80" rx="12"/><text class="mono sm" x="300"  y="340">PS(id)</text>
  <rect class="box" x="580"  y="300" width="440" height="80" rx="12"/><text class="mono sm" x="800"  y="340">SG(request_info)</text>
  <rect class="box" x="1080" y="300" width="440" height="80" rx="12"/><text class="mono sm" x="1300" y="340">PG(http_globals)</text>
  <rect class="box" x="80"   y="410" width="440" height="80" rx="12"/><text class="mono sm" x="300"  y="450">EG(…)</text>
  <rect class="box" x="580"  y="410" width="440" height="80" rx="12"/><text class="mono sm" x="800"  y="450">SAPI state</text>
  <rect class="box" x="1080" y="410" width="440" height="80" rx="12"/><text class="mono sm" x="1300" y="450">extension globals</text>
  <g class="fragment" data-fragment-index="1">
    <rect class="hl" x="300" y="50" width="320" height="100" rx="12"/>
    <text class="hot-t b" x="460" y="200">OOM here</text>
    <rect class="hot" x="80"   y="300" width="440" height="80" rx="12"/><text class="dark-t mono sm" x="300"  y="340">PS(id)</text>
    <rect class="hot" x="580"  y="300" width="440" height="80" rx="12"/><text class="dark-t mono sm" x="800"  y="340">SG(request_info)</text>
    <rect class="hot" x="1080" y="410" width="440" height="80" rx="12"/><text class="dark-t mono sm" x="1300" y="450">extension globals</text>
  </g>
  <g class="fragment current-visible" data-fragment-index="1"><text class="hot-t b" x="800" y="590">half set, or still pointing into the last request</text></g>
  <g class="fragment" data-fragment-index="2">
    <rect x="40" y="290" width="1520" height="210" fill="#191919"/>
    <rect class="box" x="80"   y="300" width="440" height="80" rx="12"/><text class="mono sm" x="300"  y="340">✓ PS(id)</text>
    <rect class="box" x="580"  y="300" width="440" height="80" rx="12"/><text class="mono sm" x="800"  y="340">✓ SG(request_info)</text>
    <rect class="box" x="1080" y="300" width="440" height="80" rx="12"/><text class="mono sm" x="1300" y="340">✓ PG(http_globals)</text>
    <rect class="box" x="80"   y="410" width="440" height="80" rx="12"/><text class="mono sm" x="300"  y="450">✓ EG(…)</text>
    <rect class="box" x="580"  y="410" width="440" height="80" rx="12"/><text class="mono sm" x="800"  y="450">✓ SAPI state</text>
    <rect class="box" x="1080" y="410" width="440" height="80" rx="12"/><text class="mono sm" x="1300" y="450">✓ extension globals</text>
    <text class="b" x="800" y="680">fix: audit every init / teardown path,</text>
    <text class="b" x="800" y="730">clear request globals consistently</text>
  </g>
</svg>

---

### The patch

<svg class="nd" viewBox="0 0 1600 800" role="img" aria-label="The patch: a fallible allocation API so request input fails softly instead of reaching the _exit() hard limit; every call site, across the engine, extensions and request parsing, needs an error path and a test">
  <text class="cap l" x="60" y="30">389 files · +10,759 / −988 lines</text>
  <rect class="used" x="60" y="55" width="918" height="70" rx="10"/>
  <text class="dark-t" x="519" y="90">tests · 6.7k</text>
  <rect class="box" x="978" y="55" width="562" height="70" rx="10"/>
  <text x="1259" y="90">code · 4.1k</text>
  <g class="fragment" data-fragment-index="1">
    <text class="cap l" x="60" y="180">fallible allocation: <tspan class="mono">femalloc()</tspan>, <tspan class="mono">ferealloc()</tspan>, <tspan class="mono">zend_string_falloc()</tspan>, …</text>
    <text class="cap sm l" x="60" y="220">over <tspan class="mono">memory_limit</tspan>: return NULL, OOM pending, instead of growing toward <tspan class="mono">_exit()</tspan></text>
    <rect class="codebg" x="60" y="250" width="1480" height="245" rx="14"/>
    <text class="mono sm l cap" x="90" y="282">/* ext/standard/string.c: str_repeat() */</text>
    <text class="mono sm l dim-t" x="90" y="325">- result = zend_string_safe_alloc(len, mult, 0, 0);</text>
    <rect class="codehl" x="70" y="347" width="1460" height="136" rx="6"/>
    <text class="mono sm l" x="90" y="370">+ result = zend_string_safe_falloc(len, mult, 0, false, /* fallible */ true);</text>
    <text class="mono sm l" x="90" y="415">+ if (UNEXPECTED(!result))</text>
    <text class="mono sm l" x="90" y="460">+     RETURN_OOM();</text>
    <text class="mono sm l cap" x="900" y="460">// back to the VM, which unwinds</text>
  </g>
  <g class="fragment" data-fragment-index="2">
    <text class="l" x="60" y="540">“We have to fix every possible entry point. If we miss one, it's a problem.”</text>
    <text class="cap sm l" x="60" y="580">every allocation that request input can grow needs this</text>
    <text class="cap sm l" x="60" y="624">engine</text>
    <rect class="box" x="60" y="646" width="186" height="54" rx="27"/><text class="mono sm" x="153" y="673">zend_string</text>
    <rect class="box" x="256" y="646" width="158" height="54" rx="27"/><text class="mono sm" x="335" y="673">zend_hash</text>
    <rect class="box" x="424" y="646" width="158" height="54" rx="27"/><text class="mono sm" x="503" y="673">smart_str</text>
    <text class="cap sm l" x="622" y="624">extensions</text>
    <rect class="box" x="622" y="646" width="143" height="54" rx="27"/><text class="mono sm" x="693.5" y="673">standard</text>
    <rect class="box" x="775" y="646" width="143" height="54" rx="27"/><text class="mono sm" x="846.5" y="673">mbstring</text>
    <rect class="box" x="928" y="646" width="86" height="54" rx="27"/><text class="mono sm" x="971" y="673">pcre</text>
    <rect class="box" x="1024" y="646" width="86" height="54" rx="27"/><text class="mono sm" x="1067" y="673">json</text>
    <rect class="box" x="1120" y="646" width="129" height="54" rx="27"/><text class="mono sm" x="1184.5" y="673">session</text>
    <rect class="cell" x="1259" y="646" width="56" height="54" rx="27"/><text class="mono sm" x="1287" y="673">…</text>
    <text class="cap sm l" x="1355" y="624">request parsing</text>
    <rect class="box" x="1355" y="646" width="129" height="54" rx="27"/><text class="mono sm" x="1419.5" y="673">rfc1867</text>
  </g>
  <g class="fragment" data-fragment-index="3">
    <text class="cap sm l" x="60" y="738">271 test files: software fault injection to fail at chosen allocation points</text>
    <text class="sm l" x="60" y="778">agentic reviews reinforced confidence · good tests let distros backport with confidence</text>
  </g>
</svg>

---

### Issue remediation

Weeks of focused work. <!-- .element: class="fragment" -->

All funded by The PHP Foundation. <!-- .element: class="fragment" -->

Volker worked on coordination and agentic testing. <!-- .element: class="fragment" -->

---

### Issue remediation

The people behind the fix <!-- .element: style="text-align: center;" -->

<table class="people" style="width: 100%; table-layout: fixed; white-space: nowrap;">
<tr>
<th>Arnaud Le Blanc</th>
<th>Ilija Tovilo</th>
<th>Jakub Zelenka</th>
</tr>
<tr>
<td><img src="github-arnaud-lb.jpg" width="200" alt="Arnaud Le Blanc" /></td>
<td><img src="github-iluuu1994.png" width="200" alt="Ilija Tovilo" /></td>
<td><img src="github-bukka.jpg" width="200" alt="Jakub Zelenka" /></td>
</tr>
<tr>
<td><a href="https://github.com/arnaud-lb">github.com/arnaud-lb</a></td>
<td><a href="https://github.com/iluuu1994">github.com/iluuu1994</a></td>
<td><a href="https://github.com/bukka">github.com/bukka</a></td>
</tr>
</table>

---

### Working with security teams

A team of experts to rely on was a massive help.

Daily sync calls in the weeks leading up to the release. <!-- .element: class="fragment" -->

Working with people using LLMs for security research every day. Different harnesses, different ideas. <!-- .element: class="fragment" -->

Changes got validated by their toolchains. <!-- .element: class="fragment" -->

OpenAI provided access and credits to help us double-check our own work. <!-- .element: class="fragment" -->

---

### Communication

How the Slack interactions went:

No AI in the communication. <!-- .element: class="fragment" -->

No meeting transcripts. People paid attention, took notes and followed up on things. <!-- .element: class="fragment" -->

The people using AI to find the bugs didn't use it to talk to each other or to make decisions. <!-- .element: class="fragment" -->

---

### Informing distros

Distributions and LTS vendors received the patches in advance, and we helped with backports and testing.

<ul>
<li class="fragment">Distributions through Openwall</li>
<li class="fragment">Remi Collet: Fedora, RHEL and remirepo packages</li>
<li class="fragment">Ondřej Surý: Debian and Ubuntu packages, deb.sury.org, Freexian</li>
<li class="fragment">Docker official PHP images</li>
<li class="fragment">Zend for their commercial backports</li>
<li class="fragment">Our own Windows builds, ready at release time</li>
</ul>

---

### Early testing

Most security patches are small.

Impact is usually easy to predict.

This one wasn't. We needed to make sure it worked.

A faulty patch could leave apps broken or vulnerable. <!-- .element: class="fragment" -->

Big thanks to Symfony, Automattic and Packagist. <!-- .element: class="fragment" -->

---

### Mitigations

We prepared mitigation advice.

Clear guidance to share with everyone.

Even mitigations can help attackers build exploits. <!-- .element: class="fragment" -->

---

### Monitoring the situation

We got in touch with WAF vendors.

Pre-established mutual non-disclosure agreements (mNDAs) from Wiz helped a lot in reaching everyone.

They helped with early detection and mitigation. <!-- .element: class="fragment" -->

Looking for in-the-wild exploitation attempts. <!-- .element: class="fragment" -->

---

### Cybersecurity Agencies

_We_ informed CISA, ENISA and others ahead of time.

> ENISA: "Where immediate remediation is not feasible, consider isolating exposed applications from public networks until fixes can be applied."

https://www.cisa.gov/news-events/alerts/2026/10/21/critical-vulnerabilities-php-require-immediate-patching

https://enisa.europa.eu/news/joint-statement-on-critical-php-vulnerabilities

---

### Prepared for a potential leak

With more people in the loop, a leak was more likely.

So we prepared.

<ul>
<li class="fragment">Announcement drafted</li>
<li class="fragment">Mitigations written</li>
<li class="fragment">Release tags and tarballs built on Monday</li>
<li class="fragment">A plan for moving the date</li>
</ul>

---

## Release week

---

### Tuesday, October 20

<ul>
<li class="fragment"><strong>~15:00 UTC</strong> CVE IDs are leaked.<br/>"Wrong" details, CVSS of 10.0.</li>
<li class="fragment">We were prepared and discussed our options.</li>
<li class="fragment">Zero reports of in-the-wild exploitation.</li>
<li class="fragment"><strong>19:30 UTC</strong> Announcement: release tomorrow.</li>
</ul>

<blockquote class="fragment">A good balance between informing defenders and not giving attackers too much time to develop exploits.</blockquote>

---

### Wednesday, October 21

Release <!-- .element: style="text-align: center" -->

<blockquote class="fragment">Through the work up to that point we were well prepared, had time to coordinate and the opportunity to protect users.</blockquote>

---

### The days after

Screenshots of "working exploits" everywhere.

Many relied on specially modified Docker containers or other shortcuts taken by the AIs.

> My agent said it's working! So it's real!

Others claimed it was impossible to exploit.

---

### Media management

I prepared a small media strategy for the team.

No live interviews. We lack the media training for that. <!-- .element: class="fragment" -->

Have background calls with journalists. Tell our story. <!-- .element: class="fragment" -->

Approve quotes. Help them get the facts right. <!-- .element: class="fragment" -->

People are always looking for a human angle on the story. Give them a genuine one. Tell your story. <!-- .element: class="fragment" -->

Everything else is up to them. We can't control what people will make of it. Just be truthful. <!-- .element: class="fragment" -->

---

## Media coverage

Exclusive interviews with the WSJ and Heise. <!-- .element: style="text-align: center" -->

<img src="wsj.avif" width="700" alt="WSJ Photo of Volker">

---

## Media coverage

Over 50 interviews, thousands of articles.

You can't control the headlines.

<blockquote class="fragment">AI Just Found a Bug That Puts Up to 70% of the World's Websites at Risk</blockquote>
<small class="fragment">The Wall Street Journal</small>

<blockquote class="fragment">php2shell:<br/> Critical flaws allow code injection in PHP</blockquote>
<small class="fragment">Heise</small>

---

### You can't win them all 🫪

> <small>Thriller about a security hole</small><br/> How a German saved the Internet

> <small>Krimi um IT-Lücke</small><br> Wie ein Deutscher das Internet rettete

<small>WDR</small>

🙈 - But well, we made the best of it.

---

### But you can win some

Genuine quotes humanized the whole affair. <!-- .element: style="text-align: center" -->

> Einer muss es ja machen.

> Well, someone's gotta do it.

---

### SNL - UK

<div style="display: flex; align-items: flex-start; gap: 20px;">
<img src="snluk.png" style="height: 520px; margin: 0; flex-shrink: 0;" alt="SNL UK news segment about PHP">
<div class="side-text" style="flex: 1; font-size: 75%;">

<!--
 > Ania: There was chaos online as millions of organisations around the world scrambled to fix critical vulnerabilities in their PHP. So, what exactly is PHP? Essentially, it’s something to do with the internet. Paddy?

-->

> \[...]
>
> Paddy: Yes, PHP is essentially related to the way the internet works. Ania?
>
> Ania: Thanks, Paddy. So that’s PHP. And we really wish it the best of luck in the stuff that’s going on with it.

</div>
</div>

---

### Why so much attention?

PHP matters. We took this seriously and informed everyone who needed to know.

A named vulnerability with a website. <!-- .element: class="fragment" -->

"Up to 70% of the world's websites". <!-- .element: class="fragment" -->

"AI found it". <!-- .element: class="fragment" -->

Governments advised temporarily isolating exposed applications if they couldn't be patched immediately. <!-- .element: class="fragment" -->

---

### Industry reactions

Positive feedback from within the PHP community.

Supportive reactions from the rest of the net as well. <!-- .element: class="fragment" -->

Sure, there are always some outliers, but I'm happy with the response and our work. <!-- .element: class="fragment" -->

Lots of support from other language communities. Anyone calling this wave a localized problem hasn't been paying attention. <!-- .element: class="fragment" -->

---

### Security in 2026

Report quality has improved a lot.

Finding issues at scale takes less effort now.<br/>Human insight helps in steering. <!-- .element: class="fragment" -->

Expertise matters more than ever to inform choices. <!-- .element: class="fragment" -->

A security announcement is a hint. A released patch is a playbook for building exploits. <!-- .element: class="fragment" -->

Finding issues is easier than fixing them. <!-- .element: class="fragment" -->

...and then everyone still has to update. <!-- .element: class="fragment" -->

---

## Every day is patch day

The last months featured daily security news<br>across the industry

https://alpha-omega.dev/blog/that-was-quite-the-week/

---

### News surrounding PHP2Shell

Linux CVE-2026-98432

> Use-after-free in the kernel's IPv4 TCP code

---

### News surrounding PHP2Shell

eMudhra

> 4

https://scotthelme.co.uk/eight-bits-of-trust-emudhras-ca-keys-cracked-in-milliseconds/

---

## And now everyone together!

Node.js CVE-2026-111497, Python, .NET, ...

> Out-of-bounds write in the Brotli decoder. Remote code execution.

---

### Cross-project vulnerabilities

OpenSSH x musl: CVE-2026-123158 - https://sshhole.com

Passwords longer than 256 bytes considered valid

> <small>We consider the root cause of this bug to be outside sshd</small>

https://www.openssh.org/releasenotes.html#10.6p2

> <small>It is my position that this is not a bug in musl<br />just an erroneous use by the caller.</small>

https://www.openwall.com/lists/musl/2026/11/05/4

---

### PHP November Release

We got a lot of attention.

Many hundreds of reports filed on GitHub.

Thousands of findings shared in other ways.

<div class="fragment">

Fixes for 17 CVEs with 5 RCEs

https://www.php.net/ChangeLog-8.php#8.5.13

</div>

---

### Dealing with the reports

Tamis: security report deduplication<br>by Alexandre Daubois

- Group duplicates and check claimed code paths <!-- .element: class="fragment" -->
- Give maintainers evidence to make a decision <!-- .element: class="fragment" -->

<div class="fragment">

https://github.com/php/tamis

Alpha-Omega case study:

https://alpha-omega.dev/blog/case-study-how-phps-security-engineer-in-residence-helped-coordinate-the-php2shell-response/

</div>

---

## Moving forward

This too shall pass <!-- .element: style="text-align: center" -->

---

### Support your Ecosystem(s)

Getting reports is cheap.

Getting help is hard.

Funding matters.

https://thephp.foundation/blog/2026/10/21/todays-php-security-release-and-how-were-strengthening-php-security/

---

### Open source projects

Preparation in open source

<ul>
<li class="fragment"><strong>Calm remediation</strong><br/>Fully automate your release process</li>
<li class="fragment"><strong>Get audits/scans proactively</strong><br/>Nobody cares more about your project than you</li>
<li class="fragment"><strong>Inform your users</strong><br/>Help people update what matters</li>
</ul>

https://thephp.foundation/blog/2026/08/19/so-you-received-a-security-report-now-what/ <!-- .element: class="fragment" -->

https://alpha-omega.dev/blog/so-you-got-your-first-ghsa-dont-panic/ <!-- .element: class="fragment" -->

---

## Takeaways for organizations

Infrastructure management isn't optional anymore. \#justPatch <!-- .element: class="fragment" -->

AI doesn't produce secure code by default.<br/>Rewrites won't absolve you from caring. <!-- .element: class="fragment" -->

Open Source is still winning.<br>
All AI builds on top of it, and with it. <!-- .element: class="fragment" -->

Explain how AI changes discovery and defense.<br/>
Your business needs time and budget to respond. <!-- .element: class="fragment" -->

---

## Thank you!

<div style="display: flex; align-items: flex-start; gap: 10px;">
<div style="flex: 1;">

Slides: **https://speakerdeck.com/edorian**

<hr />

**Anything I can help with?**

Talk to me today!

Reach out later: **volker@thephp.foundation**

Not PHP related?<br>Check https://www.seirs.dev

</div>
<img src="edorian_speakerdeck_qr_logo.png" style="width: 300px; flex-shrink: 0;" alt="QR code for https://speakerdeck.com/edorian">
</div>

<!-- References / Articles to read for context:

PHP2Shell

https://thephp.foundation/blog/2026/10/21/todays-php-security-release-and-how-were-strengthening-php-security/
https://www.php.net/archive/2026.php#2026-10-21-5
https://calif.io/php2shell/
https://www.wiz.io/blog/php2shell-php-rce
https://ilia.ws/blog/php2shell-two-ways-php-corrupts-its-own-memory
https://scherzer.dev/Blog/20261022-php2shell-timeline

Background

https://www.linuxfoundation.org/press/linux-foundation-announces-12.5-million-in-grant-funding-from-leading-organizations-to-advance-open-source-security
https://alpha-omega.dev/
https://thephp.foundation/blog/2026/05/18/announcing-ecosystem-security-team/
https://ostif.org/php-audit-complete/
https://blog.quarkslab.com/security-audit-of-php-src.html

Governments

https://www.cisa.gov/news-events/alerts/2026/10/21/critical-vulnerabilities-php-require-immediate-patching
https://enisa.europa.eu/news/joint-statement-on-critical-php-vulnerabilities
https://t3n.de/news/php2shell-sicherheitsluecke-bsi-warnung-server-update-1769356/
https://www.theregister.com/cyber-crime/2026/10/27/cisa-confirms-php2shell-under-attack-as-researchers-clock-successful-exploits/5305681

Media

https://www.wsj.com/tech/cybersecurity/ai-just-found-a-bug-that-puts-up-to-70-of-the-worlds-websites-at-risk-fd0902ea
https://www.heise.de/en/news/php2shell-Critical-flaws-allow-code-injection-in-PHP-11494897.html
https://www1.wdr.de/nrw/volker-dusch-interview-100.html
https://laravel-news.com/volker-dusch-php-rce-disclosure
https://star2shell.com/
https://terminal2shell.com/

Everything else that month

https://docs.gitlab.com/releases/patches/patch-release-gitlab-19-4-2-released/
https://www.ruby-lang.org/en/news/2026/10/23/regexp-fixes-for-gitlab-cves/
https://www.bleepingcomputer.com/news/security/critical-linux-kernel-flaw-allows-remote-root-attacks-on-mptcp-servers/
https://scotthelme.co.uk/eight-bits-of-trust-emudhras-ca-keys-cracked-in-milliseconds/
https://www.rapid7.com/blog/post/etr-cve-2026-111497-critical-out-of-bounds-write-in-the-node-js-brotli-decoder/
https://sshhole.com/
https://www.openssh.org/releasenotes.html
https://www.openwall.com/lists/musl/2026/11/05/4

PHP background, runtime and tooling

Origins and influence

https://www.php.net/manual/en/history.php.php
https://engineering.fb.com/2012/11/29/open-source/speeding-up-php-based-development-with-hiphop-vm/
https://engineering.fb.com/2014/03/20/developer-tools/hack-a-new-programming-language-for-hhvm/
https://hhvm.com/blog/2018/09/12/end-of-php-support-future-of-hack.html
https://engineering.fb.com/2010/02/09/developer-tools/xhp-a-new-way-to-write-php/
https://legacy.reactjs.org/blog/2016/09/28/our-first-50000-stars.html#adding-jsx
https://slack.engineering/taking-php-seriously/
https://slack.engineering/hacklang-at-slack-a-better-php/
https://engineering.fb.com/2016/03/09/data-center-engineering/facebook-s-new-front-end-server-design-delivers-on-performance-without-sucking-up-power/

Products and frameworks

https://github.com/kimai/kimai
https://www.bookstackapp.com/
https://github.com/grokability/snipe-it
https://github.com/matomo-org/matomo
https://github.com/roundcube/roundcubemail
https://wordpress.org/about/requirements/
https://www.drupal.org/docs/getting-started/system-requirements/php-requirements
https://docs.typo3.org/m/typo3/tutorial-getting-started/main/en-us/Installation/SystemRequirements/Index.html
https://github.com/shopware/shopware
https://experienceleague.adobe.com/en/docs/commerce-operations/installation-guide/system-requirements
https://github.com/PrestaShop/PrestaShop
https://github.com/Sylius/Sylius
https://docs.nextcloud.com/server/stable/admin_manual/installation/system_requirements.html
https://www.mediawiki.org/wiki/Manual:Installation_requirements
https://www.mediawiki.org/wiki/MediaWiki
https://moodledev.io/general/releases/5.1
https://glpi-install.readthedocs.io/en/latest/prerequisites.html
https://symfony.com/what-is-symfony
https://laravel.com/docs

Types and static analysis

https://www.php.net/manual/en/language.types.declarations.php
https://phpstan.org/
https://mago.carthage.software/latest/en/
https://psalm.dev/docs/security_analysis/

Execution and memory management

https://www.php.net/manual/en/book.opcache.php
https://github.com/php/php-src/blob/master/Zend/zend_vm_execute.h
https://docs.python.org/3/glossary.html#term-bytecode
https://docs.oracle.com/javase/specs/jvms/se25/html/jvms-2.html
https://www.php.net/manual/en/install.fpm.php
https://www.phpinternalsbook.com/php7/extensions_design/php_lifecycle.html
https://www.phpinternalsbook.com/php7/zvals/memory_management.html
https://docs.aws.amazon.com/lambda/latest/dg/lambda-runtime-environment.html
https://docs.aws.amazon.com/lambda/latest/dg/best-practices.html
https://www.php.net/manual/en/session.configuration.php#ini.session.save-handler
https://www.php.net/manual/en/session.configuration.php#ini.session.save-path
https://www.php.net/manual/en/features.gc.collecting-cycles.php
https://www.php.net/manual/en/book.ffi.php
https://www.php.net/manual/en/security.database.sql-injection.php

Runtime security

https://marc.info/?l=bugtraq&m=101484705523351&w=2
https://marc.info/?l=bugtraq&m=108981780109154&w=2
https://www.php.net/releases/5_3_10.php
https://ubuntu.com/security/notices/USN-1358-2
https://bugs.php.net/bug.php?id=61910
https://www.php.net/archive/2012.php
https://www.php.net/ChangeLog-7.php#7.3.11
https://github.com/neex/phuip-fpizdam
https://github.com/php/php-src/security/advisories/GHSA-3qgc-jrrr-25jv
https://devco.re/blog/2024/06/06/security-alert-cve-2024-4577-php-cgi-argument-injection-vulnerability-en/
https://github.com/php/php-src/tree/master/Zend

Security engineering and the wider wave

https://www.seirs.dev/
https://www.ilia.ws/blog/php2shell-two-ways-php-corrupts-its-own-memory
https://github.com/php/php-src/security/advisories/GHSA-w8hw-w9fx-j79w
https://github.com/php/php-src/security/advisories/GHSA-6wmf-4rv5-p3rp
https://github.com/CVEProject/cvelistV5/blob/main/cves/2026/98xxx/CVE-2026-98432.json
https://github.com/google/brotli/releases/tag/v1.2.1
https://www.php.net/ChangeLog-8.php#8.5.13
https://github.com/php/tamis
https://thephp.foundation/blog/2026/07/14/welcoming-alexandre-daubois/
https://www.youtube.com/watch?v=L3AxF6do9lM

-->
