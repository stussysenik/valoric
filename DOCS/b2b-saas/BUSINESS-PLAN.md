# Valoric B2B SaaS Business Plan
**Managed Self-Hosting Design Platform for Teams**  
*Dated: 2026-08-15 | Stage: -1 → 0*

---

## 1. Executive Summary

Valoric is an AI-native design platform for B2B teams that combines visual design editing, code generation, and managed self-hosting. We compete with paper.design ($34M Series A, 25x ARR growth) by offering what they can't: full data sovereignty, on-premise deployment, and a design-to-production pipeline that runs inside your infrastructure.

**The wedge**: Design teams at regulated industries (finance, healthcare, government) cannot use cloud-native design tools because of compliance requirements. Valoric gives them the same AI-native experience with zero data leaving their control.

---

## 2. Market Analysis

### The Shift
- Paper renders HTML/CSS natively — designs connect directly to production code
- AI coding agents (Cursor, Lovable, Vercel v0) are replacing hand-coded UI
- Design tools must bridge visual design and code generation or become irrelevant
- Engineering teams adopt coding agents — designers must thrive in this agentic era

### The Gap
- **Figma**: Cloud-only, no native code generation, compliance issues for regulated industries
- **Paper.design**: Cloud-native only, $34M funded but no self-hosting option
- **Penpot**: Open source but no AI generation, no managed hosting
- **Onlook**: Open source but focused on individual developers, no B2B features

### The Opportunity
- **TAM**: $15B+ design tools market (Figma, Adobe, Sketch)
- **SAM**: $2B+ regulated industries (finance, healthcare, government, defense)
- **SOM**: $200M+ self-hosted design tool segment growing 40% YoY

---

## 3. Product Vision

**24/7 Designer in Your Pocket**: An AI-native design platform that generates production-ready UI from descriptions, runs anywhere (cloud, on-prem, air-gapped), and deploys to any target (web, mobile, desktop).

**Three verbs, one document**: Design visually, describe motion, generate code — all on the same document, all in real-time.

**Key Differentiators**:
1. **Managed self-hosting**: One-click deploy to your cloud (AWS, GCP, Azure) or on-premise
2. **AI-native generation**: Describe what you want, get production-ready designs
3. **Multi-target export**: React, Vue, Svelte, Flutter, HTML/CSS, WASM, WebGPU
4. **Design system as code**: Shared components, tokens, guidelines — all version-controlled
5. **Approval workflows**: Review, approve, request changes — built for B2B

---

## 4. B2B Value Proposition

### For Design Teams
- **Shared design system**: Components, tokens, and guidelines that everyone uses
- **AI generation**: Describe what you want, get designs in seconds
- **Real-time collaboration**: Multiple designers on the same document
- **Version control**: Git-like history for designs

### For Engineering Teams
- **Code export**: React, Vue, Svelte, Flutter — production-ready code
- **Design-to-code pipeline**: No more "design handoff" — designs ARE code
- **API-first**: Integrate with CI/CD, design tokens in package.json
- **WASM + WebGPU**: Near-native performance in browser

### For IT/Compliance Teams
- **Self-hosting**: Deploy on-premise or in your cloud (AWS, GCP, Azure)
- **Data sovereignty**: Zero data leaves your infrastructure
- **SSO/SAML**: Enterprise authentication
- **Audit logs**: Complete record of who changed what
- **SOC 2 / HIPAA / FedRAMP**: Compliance-ready architecture

---

## 5. Microconf Principles Applied

Microconf is the conference for bootstrapped SaaS founders. The principles that apply to Valoric:

### 5.1 Start Small, Iterate Fast
- Don't build for everyone — start with one specific B2B wedge
- **Initial target**: Design teams at fintech startups (5-50 people) who need self-hosting
- Expand to healthcare, government, and enterprise after product-market fit

### 5.2 Product-Led Growth
- **Free tier**: Individual designers can use the cloud version free
- **Team tier**: $29/seat/month for shared workspaces, design systems, collaboration
- **Enterprise tier**: Custom pricing for self-hosting, SSO, compliance, support
- **Viral loop**: Designers invite engineers, engineers invite their teams

### 5.3 Recurring Revenue
- Monthly/annual subscriptions (MRR/ARR)
- Self-hosting license: $500-5000/month depending on deployment size
- Managed hosting: 30-50% margin on top of infrastructure costs

### 5.4 Lifetime Value > Customer Acquisition Cost
- Target LTV:CAC ratio of 3:1 or higher
- Reduce churn through design system lock-in (hard to migrate away from)
- Expand revenue through seat expansion and tier upgrades

### 5.5 Niche Focus
- Don't compete with Figma on features — compete on compliance and self-hosting
- Own the "regulated industries" niche first
- Then expand to adjacent niches

### 5.6 Bootstrapping vs VC
- **Bootstrap phase** (now → $10K MRR): Build with personal funds, prove product-market fit
- **Seed round** ($10K → $50K MRR): Raise $1-2M to accelerate growth
- **Series A** ($50K+ MRR): Scale to $100K+ MRR with institutional capital

---

## 6. Revenue Model

### Freemium Tiers

| Tier | Price | Features |
|------|-------|----------|
| **Free** | $0 | Cloud-only, 3 projects, community support |
| **Pro** | $29/mo | Unlimited projects, AI generation, export |
| **Team** | $29/seat/mo | Shared workspaces, design system, collaboration, approval workflows |
| **Business** | $99/seat/mo | SSO, audit logs, priority support, advanced permissions |
| **Enterprise** | Custom | Self-hosting, compliance, dedicated support, SLA |

### Managed Hosting (B2B Wedge)

| Deployment | Price | Description |
|------------|-------|-------------|
| **Starter** | $500/mo | Single-node, up to 25 users, AWS/GCP/Azure |
| **Growth** | $2,000/mo | Multi-node, up to 100 users, HA |
| **Enterprise** | Custom | Unlimited users, air-gapped, FedRAMP |

### Revenue Projections (Conservative)

| Timeline | MRR | Customers | ARR |
|----------|-----|-----------|-----|
| 6 months | $5,000 | 50 free, 10 paid | $60,000 |
| 12 months | $25,000 | 200 free, 50 paid | $300,000 |
| 18 months | $75,000 | 500 free, 150 paid | $900,000 |
| 24 months | $200,000 | 1000 free, 400 paid | $2,400,000 |

---

## 7. Go-to-Market Strategy

### Phase 1: Developer Advocacy (Months 1-3)
- Publish the open-source reference implementation (Haxe workbench)
- Write blog posts comparing self-hosted vs cloud design tools
- Build in public on Twitter/X, LinkedIn, Hacker News
- Target: 1000 GitHub stars, 100 waitlist signups

### Phase 2: Design Community (Months 4-6)
- Launch on Product Hunt, Designer News
- Partner with design influencers for tutorials
- Create templates and design systems as marketing
- Target: 5000 free users, 50 paid

### Phase 3: B2B Sales (Months 7-12)
- Cold outreach to design teams at fintech/healthcare companies
- Offer free security audits and compliance consultations
- Attend design + developer conferences
- Target: 20 enterprise trials, 5 closed deals

### Phase 4: Scale (Months 13-24)
- Hire sales team for enterprise
- Build partner channel (design agencies, system integrators)
- Expand to government and defense
- Target: $200K MRR, Series A

---

## 8. Technical Architecture

### The Stack

| Layer | Technology | Why |
|-------|------------|-----|
| **Kernel** | Rust → WASM | Memory safety, performance, browser + native |
| **GUI** | Haxe | One canonical native/web workbench |
| **Web Seam** | TypeScript | Replaceable web adapter |
| **Inference** | Cerebras + self-hosted | Fast AI generation, data sovereignty |
| **Storage** | SQLite + file system | Local-first, offline-capable |
| **Sync** | CRDT-based | Real-time collaboration without server |
| **Deployment** | Docker + Kubernetes | Self-hosted, cloud-agnostic |

### Self-Hosting Architecture

```
┌─────────────────────────────────────────────────┐
│                  Valoric Enterprise              │
├─────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────┐ │
│  │ Design      │  │ AI          │  │ Deploy  │ │
│  │ Workbench   │  │ Generation  │  │ Pipeline│ │
│  └─────────────┘  └─────────────┘  └─────────┘ │
├─────────────────────────────────────────────────┤
│  SSO/SAML │ Audit Logs │ RBAC │ Compliance      │
├─────────────────────────────────────────────────┤
│  Your Cloud (AWS/GCP/Azure) │ On-Premise       │
└─────────────────────────────────────────────────┘
```

### Compliance Roadmap
- **SOC 2 Type II**: Month 6-9
- **HIPAA**: Month 9-12
- **FedRAMP**: Month 12-18

---

## 9. Design System Maturity Levels (Pietro Levels)

*Interpretation: A maturity model for how sophisticated a team's design system is with Valoric*

### Level 0: No Design System
- Every designer makes their own decisions
- No shared components or tokens
- **Valoric value**: Get started with AI generation

### Level 1: Token System
- Shared color, typography, spacing tokens
- Consistent visual language across products
- **Valoric value**: Token management, automatic application

### Level 2: Component Library
- Reusable UI components (buttons, inputs, cards)
- Component documentation and usage guidelines
- **Valoric value**: Component creation, versioning, sharing

### Level 3: Pattern Library
- Page patterns and templates (dashboard, settings, list)
- Composition guidelines and best practices
- **Valoric value**: AI-powered pattern generation and customization

### Level 4: Design System as Code
- Design system is version-controlled, tested, deployed
- Design tokens published as npm packages
- CI/CD pipeline for design system changes
- **Valoric value**: Full code export, API-first design system

### Level 5: Agent-Native Design System
- AI agents can create, modify, and extend the design system
- Design system evolves through AI + human collaboration
- Self-healing design system that learns from usage
- **Valoric value**: The endgame — AI-native design at scale

---

## 10. Competitive Analysis

### Paper.design (Direct Competitor)
- **Strengths**: $34M funded, 25x ARR growth, strong brand, agentic workflows
- **Weaknesses**: Cloud-only, no self-hosting, no compliance features
- **Our advantage**: Data sovereignty, self-hosting, regulated industries

### Figma (Incumbent)
- **Strengths**: Market leader, huge ecosystem, FigJam, widgets
- **Weaknesses**: Cloud-only, no code generation, Adobe acquisition concerns
- **Our advantage**: AI-native, code export, self-hosting

### Penpot (Open Source)
- **Strengths**: Open source, self-hostable, growing community
- **Weaknesses**: No AI generation, no managed hosting, no B2B features
- **Our advantage**: AI-native, managed hosting, enterprise features

### Onlook (Open Source)
- **Strengths**: Open source, visual editor for React, 26.5k stars
- **Weaknesses**: Individual focus, no B2B features, no self-hosting
- **Our advantage**: B2B features, self-hosting, multi-target export

---

## 11. Funding Strategy

### Pre-Seed (Now)
- **Amount**: $500K (friends + family, angel investors)
- **Use**: Build MVP, hire 2-3 engineers, first customers
- **Timeline**: 6 months
- **Target**: $10K MRR, product-market fit signals

### Seed Round
- **Amount**: $2-3M
- **Lead**: Design-focused VC or microconf-style investors
- **Use**: Scale engineering, build sales team, compliance
- **Timeline**: 12-18 months
- **Target**: $50K MRR, 100+ paying teams

### Series A
- **Amount**: $10-15M
- **Lead**: Tier-1 VC (Accel, Sequoia, Benchmark)
- **Use**: Scale to $200K+ MRR, enterprise sales, international
- **Timeline**: 24-30 months
- **Target**: $200K MRR, path to $1M MRR

### Investor Targets
- **Accel** (led Paper's round — they understand the space)
- **Designer Fund** (design-focused, led by designers)
- **Basecase** (seed-stage, technical founders)
- **Angel designers** from Figma, Framer, Linear

---

## 12. Key Metrics (Microconf Dashboard)

| Metric | Current | 6mo Target | 12mo Target | 24mo Target |
|--------|---------|------------|-------------|-------------|
| MRR | $0 | $5K | $25K | $200K |
| Free Users | 0 | 1,000 | 5,000 | 25,000 |
| Paid Teams | 0 | 10 | 50 | 400 |
| ARR | $0 | $60K | $300K | $2.4M |
| Churn (monthly) | — | <5% | <3% | <2% |
| LTV:CAC | — | 2:1 | 3:1 | 5:1 |
| NPS | — | 30 | 40 | 50 |

---

## 13. Immediate Next Actions

1. ✅ Build reference library (competitive research)
2. ✅ Install Zed (code browsing)
3. 🔄 Build focused prototype (AI design generation workflow)
4. 🔄 Create pitch deck (10 slides for pre-seed)
5. 🔄 Draft security whitepaper (for compliance conversations)
6. 🔄 Build waitlist landing page
7. 🔄 Publish first blog post (why self-hosted design tools matter)

---

## 14. Risks and Mitigations

| Risk | Likelihood | Impact | Mitigation |
|------|------------|--------|------------|
| Can't compete with Paper's funding | High | High | Focus on compliance/self-hosting wedge they can't address |
| Self-hosting complexity | Medium | High | Managed hosting first, self-hosting as upgrade |
| AI generation quality | Medium | High | Corpus learning loop, human-in-the-loop approval |
| Long enterprise sales cycles | High | Medium | Start with SMBs, prove value, expand upmarket |
| Open source competition | Low | Medium | B2B features, managed hosting, compliance are proprietary |

---

*This plan is a living document. Update monthly with actual metrics and learnings.*
