---
title: "Trapez"
description: "Federated collaboration for regulated European organisations. Single-tenant, open source, built on the Matrix protocol."

hero:
  lines:
    - "Two companies."
    - "Two servers."
    - "One room."
  lede: >-
    Trapez is a collaboration platform built on the Matrix protocol. Each
    organisation runs its own homeserver and keeps its own data. Shared rooms
    cross the boundary between them without either side handing over control.

status:
  label: "Early development"
  text: >-
    The client and the server stack run, the feature set is incomplete, and
    nothing here is ready for production use. That makes this the useful moment
    to tell us what your organisation would need, while it still shapes what
    gets built first.

platform:
  heading: "Collaboration that crosses company lines"
  intro: >-
    Most tools solve cross-company work by putting everyone into one vendor's
    tenant. Trapez solves it by connecting servers that stay separate.
  claims:
    - title: "Your server, your data"
      body: >-
        Every customer runs a single-tenant instance on infrastructure they
        choose. There is no shared pool, and no operator in the middle who
        could read along.
    - title: "Federation instead of guest accounts"
      body: >-
        Matrix connects homeservers directly. People from a supplier, an
        auditor or a subsidiary join a shared room authenticated by their own
        organisation, under their own identity.
    - title: "Support sessions that leave evidence"
      body: >-
        Screen sharing runs in the browser over WebRTC, with nothing to install
        on the machine being supported. Sessions are recorded in the Matrix
        event graph and can be archived as video.
    - title: "Open from client to deployment"
      body: >-
        Client, homeserver configuration and container setup are published
        under Apache 2.0. What runs in your data centre is what you can read
        on GitHub.

compliance:
  heading: "What a review will ask for"
  intro: >-
    DORA and the GDPR turn questions about where data sits and who can reach it
    into things you have to evidence. Trapez is built so those answers are
    technical facts rather than vendor assurances.
  rules:
    - term: "Data location"
      body: "You choose the host. Nothing replicates to a region you did not pick."
    - term: "Processors"
      body: >-
        A single-tenant instance has no sub-processor chain to disclose,
        because there is no one else in the path.
    - term: "Audit trail"
      body: >-
        Room membership, messages and support sessions are recorded in the
        Matrix event graph, which is exportable and tamper-evident.
    - term: "Deletion"
      body: >-
        Removing data means removing it from a server you operate, not filing
        a request with a vendor and waiting.
    - term: "Exit"
      body: >-
        An open protocol and open source: the homeserver keeps running even if
        the supplier relationship ends.
  caveat: >-
    Trapez is software, not a certificate. It does not make an organisation
    DORA-compliant on its own — compliance covers processes, contracts and
    governance well beyond any single tool. What the software can do is make
    the technical evidence available instead of absent.

contact:
  heading: "Talk to us early"
  intro: >-
    The project is being built now. Requirements that arrive while the
    architecture is still soft are the ones that get met properly.
  blocks:
    - title: "General enquiries and security reports"
      href: "mailto:contact@trapez.chat"
      link: "contact@trapez.chat"
      note: "Please report security issues by e-mail only, never in a public issue."
    - title: "Source and issue tracker"
      href: "https://github.com/trapez-project/trapez-chat-client"
      link: "github.com/trapez-project"
      note: "Bugs and feature requests belong in the tracker, so the discussion stays public and searchable."
---
