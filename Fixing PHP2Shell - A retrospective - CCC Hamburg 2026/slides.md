# Fixing PHP2Shell<br>A Retrospective <!-- .element: style="font-size: 1.9em; text-wrap: balance" -->

Volker "edorian" Dusch <!-- .element: style="text-align: center" -->

<small style="width:100%; text-align: center">Ecosystem Security Lead at The PHP Foundation</small>

Nora Dossche <!-- .element: style="text-align: center" -->

<small style="width:100%; text-align: center">php-src core maintainer and PhD student at Ghent University</small>

40C3 · Hamburg · 28 December 2026 <!-- .element: style="text-align: center" -->

---

### Intro

Nora <!-- .element: class="fragment" -->

- TODO <!-- .element: class="fragment" -->
- TODO <!-- .element: class="fragment" -->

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

- Empowering people to create on the web. <!-- .element: class="fragment" -->
- A text editor, a shared host and an idea. <!-- .element: class="fragment" -->
- A generation learned to programming by making things on the web <!-- .element: class="fragment" -->

---

### Getting started with programming

Alongside Perl, PHP enabled beginners to build things for the web and express themselves.

- In recent years, more of this education is done by the Python and JavaScript communities <!-- .element: class="fragment" -->
- The beginner mistakes moved along with them <!-- .element: class="fragment" -->
- PHP and its ecosystem have grown up <!-- .element: class="fragment" -->

---

### PHP today - The language

Community owned and driven<br/>Not beholden to any big corporation.

Fast, memory safe, easily scalable. <!-- .element: class="fragment" -->

Mature tooling for the whole software lifecycle. <!-- .element: class="fragment" -->

Testing, debugging, profiling, static analysis, fuzzing. <!-- .element: class="fragment" -->

A stable platform with an established ecosystem. <!-- .element: class="fragment" -->

---

### PHP today - Users

Lots of profitable businesses.

Many free and open source applications, self-hosted.

A backbone of digital sovereignty.

Very similar to the Ruby community in many aspects.

---

### PHP today - Examples

- CMS: WordPress, Drupal, TYPO3 <!-- .element: class="fragment" -->
- Shops: Shopware, Magento, PrestaShop, Sylius <!-- .element: class="fragment" -->
- Learning platforms: Moodle, ILIAS <!-- .element: class="fragment" -->
- Wikis: MediaWiki (Wikipedia) <!-- .element: class="fragment" -->
- Time tracking: Kimai. <!-- .element: class="fragment" -->
- Web analytics: Matomo. <!-- .element: class="fragment" -->
- Frameworks for SaaS and APIs:<br>Symfony, Laravel, Yii, CakePHP, ... <!-- .element: class="fragment" -->

---

### Modern PHP

OOP mirroring Java's object model.

Static analysis before deployment.<br>Types enforced at runtime.

```php
<?php
final readonly class PoolConfig {
    public function __construct(public int $workers) {}
}

$config = new PoolConfig(workers: 4); // OK

$input = json_decode('{"workers":"many"}', associative: true);
$config = new PoolConfig($input['workers']); // TypeError
```

```text
Argument #1 ($workers) must be of type int, string given
```

---

### Security history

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

None of them requiring coordination on this scale.

We haven't had much practice. <!-- .element: class="fragment" -->

---

# PHP2Shell

---

## How did we get here?

In March 2026, the Linux Foundation announced a grant to strengthen open source security.

https://www.linuxfoundation.org/press/linux-foundation-announces-12.5-million-in-grant-funding-from-leading-organizations-to-advance-open-source-security

> Alpha-Omega’s mission is to protect society by catalyzing sustainable security improvements across open source.

https://alpha-omega.dev/

---

### Ecosystem Security

The grant funded the creation of the Ecosystem Security Team at The PHP Foundation.

Our goal:<br>Support our open source maintainers.<br>Help secure PHP libraries and applications. <!-- .element: class="fragment" -->

https://thephp.foundation/blog/2026/05/18/announcing-ecosystem-security-team/ <!-- .element: class="fragment" -->

---

### Security Engineers in Residence

<ul>
<li class="fragment"><strong>Rapid response</strong><br/>Help in moments of urgency</li>
<li class="fragment"><strong>Triage and disclosure</strong><br/>Report issues while respecting maintainer bandwidth</li>
<li class="fragment"><strong>Cross-ecosystem collaboration</strong><br/>Build up open source resources across languages</li>
<li class="fragment"><strong>Tooling</strong><br/>Ensure access to models and scanning budget</li>
<li class="fragment"><strong>Storytelling</strong><br/>Provide reassurance and share learnings</li>
</ul>

https://seirs.dev/ <!-- .element: class="fragment" -->

---

### The audit that found PHP2Shell

Part of our ecosystem security work<br> is arranging audits for PHP projects.

I reached out to Patch the Planet. <!-- .element: class="fragment" -->

Calif got in touch, and we set up an audit. <!-- .element: class="fragment" -->

Ryan at Calif, familiar with PHP, leveraging LLMs, begins his work. <!-- .element: class="fragment" -->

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

### 2026 - Issue discovery

<ul>
<li class="fragment"><strong>July 30</strong><br/> Calif audits PHP under OpenAI's "Patch the Planet".</li>
<li class="fragment"><strong>August 11</strong><br /> Calif reports an unconditional RCE.</li>
<li class="fragment">OpenAI shares more related findings. Triage begins.</li>
<li class="fragment"><strong>August 14</strong><br/> Calif shares the exploit with the php-src security team.</li>
<li class="fragment"><strong>August 24</strong><br/>Wiz reports new vectors to the same underlying issue.</li>
<li class="fragment"><strong>September 18</strong><br/>OpenAI reports further attack vectors.</li>
</ul>

---

<!-- Nora: add slides here. -->

## Inside PHP2Shell

Nora Dossche <!-- .element: style="text-align: center" -->

---

### Issue remediation

Weeks of focused work. <!-- .element: class="fragment" -->

All funded by The PHP Foundation. <!-- .element: class="fragment" -->

Volker worked on coordination and with agentic testing. <!-- .element: class="fragment" -->

<!-- TODO -->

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

### Find and fix every vector

TODO: Move to Nora's part of the slides

<blockquote>We have to fix every possible entry point. <br/>If we miss one, it's a problem.</blockquote>

Agentic reviews reinforced confidence.

Good tests helped distros build and backport with confidence.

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

### Informing governments

_We_ informed CISA, ENISA and others ahead of time.

They passed information to national CERTs & partners.

https://www.cisa.gov/news-events/alerts/2026/10/21/critical-vulnerabilities-php-require-immediate-patching

https://enisa.europa.eu/news/joint-statement-on-critical-php-vulnerabilities

---

### Coordinated public warnings

> ENISA: "Where immediate remediation is not feasible, consider isolating exposed applications from public networks until fixes can be applied."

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

<blockquote class="fragment">A good balance of informing defenders while not giving attackers too much time to develop exploits.</blockquote>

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

People are always looking for a human angle for the story. Give them a genuine one. Tell your story. <!-- .element: class="fragment" -->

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

### What's different now

Finding issues at scale takes less effort now.<br/>Human insight helps in steering. <!-- .element: class="fragment" -->

Expertise matters more than ever to inform choices. <!-- .element: class="fragment" -->

A security announcement is a hint. A released patch is a playbook for building exploits. <!-- .element: class="fragment" -->

Finding issues is easier than fixing them. <!-- .element: class="fragment" -->

...and then everyone still has to update. <!-- .element: class="fragment" -->

---

## Now every day is patch day

---

### Highlights around PHP2Shell

Linux CVE-2026-98432

> Use-after-free in the kernel's IPv4 TCP code

---

### Highlights around PHP2Shell

eMudhra

> 4

https://scotthelme.co.uk/eight-bits-of-trust-emudhras-ca-keys-cracked-in-milliseconds/

---

## And now everyone together!

Node CVE-2026-111497, Python, .NET, ...

> Out-of-bounds write in the Brotli decoder. Remote code execution.

---

### Cross-project vulnerabilities

OpenSSH x musl: CVE-2026-123158 - https://sshhole.com

Password longer than 256 bytes considered valid

> <small>We consider the root cause of this bug to be outside sshd</small>

https://www.openssh.org/releasenotes.html#10.6p2

> <small>It is my position that this is not a bug in musl<br />just an erroneous use by the caller.</small>

https://www.openwall.com/lists/musl/2026/11/05/4

---

### PHP November Release

We got a lot of attention.

Many hundred reports filed on GitHub.

Thousands of findings shared in other ways.

<div class="fragment">

Fixes for 17 CVEs with 5 RCEs

https://www.php.net/ChangeLog-8.php#8.5.13

</div>

---

### Dealing with the reports

TAMIS: security report deduplication<br>by Alexandre Daubois

- Group duplicates and check claimed code paths <!-- .element: class="fragment" -->
- Give maintainers evidence to make a decision <!-- .element: class="fragment" -->

<div class="fragment">

https://github.com/php/tamis

Alpha-Omega case study:

https://alpha-omega.dev/blog/case-study-how-phps-security-engineer-in-residence-helped-coordinate-the-php2shell-response/

</div>

---

## Moving forward

---

### Open source projects

<ul>
<li class="fragment"><strong>Be prepared</strong><br/>Fully automate your release process</li>
<li class="fragment"><strong>Get audits/scans proactively</strong><br/>Nobody cares more about your project than you</li>
<li class="fragment"><strong>Inform your users</strong><br/>Help people update what matters</li>
</ul>

A guide the Foundation prepared: <!-- .element: class="fragment" -->

https://thephp.foundation/blog/2026/08/19/so-you-received-a-security-report-now-what/ <!-- .element: class="fragment" -->

---

### Organizations

Everyone is fixing things at the moment.

Know your infrastructure and patch. Regularly.

Not only when things are in the news. <!-- .element: class="fragment" -->

- OS: unattended-upgrades or a rebuild pipeline. <!-- .element: class="fragment" -->
- Containers: Pull updated base images, rebuild your application images, and redeploy. <!-- .element: class="fragment" -->
- Languages: Stay on supported versions. <!-- .element: class="fragment" -->
- Libraries and frameworks: Get on supported versions. <!-- .element: class="fragment" -->
- Not every fix is announced: Update regularly. <!-- .element: class="fragment" -->

---

### Support your Ecosystem(s)

Why funding matters

https://thephp.foundation/blog/2026/10/21/todays-php-security-release-and-how-were-strengthening-php-security/

---

## Takeaways

Infrastructure management isn't optional anymore. \#justPatch <!-- .element: class="fragment" -->

AI doesn't write secure code by default.<br/>Rewrites won't absolve you from caring. <!-- .element: class="fragment" -->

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

Discord: #ecosystem-security@phpc

Invite: https://discord.com/invite/RYajXKxuuK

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
