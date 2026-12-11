Feature: Society expense claims
  Members submit fictional expenses and officers review them without
  crossing society boundaries or breaking the simulated budget rules.

  Background:
    Given the two demonstration societies have been seeded

  Scenario: A member submits a claim with a fictional receipt
    Given I am signed in as the "computer" society's "member"
    When I submit a claim for "Workshop refreshments" costing 1800 cents with a receipt
    Then I should see "Expense claim submitted."
    And the current claim should have status "submitted"
    And I can download its fictional receipt

  Scenario: An officer requests revisions and the member edits and resubmits
    Given the current claim is "Conference supplies" in the "computer" society
    And I am signed in as the "computer" society's "officer"
    When I request revisions with the note "Please itemize the refreshments"
    Then the current claim should have status "revision_requested"
    When I sign out
    And I sign in as the "computer" society's "member"
    And I edit the claim to cost 2000 cents and resubmit it
    Then the current claim should have status "submitted"
    When I sign out
    And I sign in as the "computer" society's "officer"
    And I approve the current claim
    Then the current claim should have status "approved"
    And the "computer" society's remaining budget should be 93000 cents

  Scenario: A rejected claim can be replaced without changing the original
    Given the current claim is "Conference supplies" in the "computer" society
    And I am signed in as the "computer" society's "officer"
    When I reject the current claim with the note "Use a corrected receipt"
    And I sign out
    And I sign in as the "computer" society's "member"
    And I submit a replacement for the rejected claim
    Then the current claim should have status "submitted"
    And it should reference the original rejected claim

  Scenario Outline: Invalid approvals preserve the claim and budget
    Given the current claim is "<claim>" in the "computer" society
    And I am signed in as the "computer" society's "officer"
    When I attempt to approve the current claim directly
    Then I should see "<error>"
    And the current claim should have status "submitted"
    And the "computer" society's remaining budget should be 95000 cents

    Examples:
      | claim                 | error                                               |
      | Officer's own expense | Members cannot approve their own claims             |
      | Over-budget purchase  | Claim exceeds the society's remaining budget        |

  Scenario: Repeated approval does not deduct the budget twice
    Given the current claim is "Conference supplies" in the "computer" society
    And I am signed in as the "computer" society's "officer"
    When I approve the current claim
    And I attempt to approve the current claim directly
    Then I should see "Only submitted claims can be reviewed"
    And the "computer" society's remaining budget should be 92500 cents

  Scenario: Approved claims cannot be edited by their submitter
    Given the current claim is "Approved event supplies" in the "computer" society
    And I am signed in as the "computer" society's "member"
    When I attempt to edit the approved claim directly
    Then I should see "Only claims awaiting revisions can be edited"
    And the current claim should have status "approved"
    And its amount should still be 5000 cents

  Scenario: Ordinary members cannot approve claims through a direct request
    Given the current claim is "Conference supplies" in the "computer" society
    And I am signed in as the "computer" society's "member"
    When I attempt to approve the current claim directly
    Then access should be denied
    And the current claim should have status "submitted"
    And the "computer" society's remaining budget should be 95000 cents

  Scenario: Officers cannot access another society's claims or receipts
    Given the current claim is "Conference supplies" in the "music" society
    And I am signed in as the "computer" society's "officer"
    When I visit the current claim
    Then access should be denied
    When I attempt to approve the current claim directly
    Then access should be denied
    When I visit its receipt directly
    Then access should be denied
    And the "music" society's remaining budget should be 95000 cents

  Scenario: Officers can filter claims awaiting review
    Given I am signed in as the "computer" society's "officer"
    When I filter the claims by "Submitted"
    Then I should see "Conference supplies"
    And I should not see "Approved event supplies"
    And I should not see "Rejected duplicate expense"

  Scenario: Invalid submissions show validation errors
    Given I am signed in as the "computer" society's "member"
    When I submit a claim without a receipt and with a zero amount
    Then I should see "Please fix the following"
    And I should see "Receipts"
    And no additional claim should be saved
