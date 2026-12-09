Feature: A society expense moves from request to settlement
  Scenario: A rejected expense can be corrected and paid exactly once
    Given the demo societies have been seeded
    When I sign in as "fern.member"
    And I submit "Posters for the plant exchange" for "36.40" with the print receipt
    Then I see the claim status "Submitted"
    When I sign in as "fern.officer"
    And I open the claim "Posters for the plant exchange"
    And I reject it with "Please remove the personal print"
    When I sign in as "fern.member"
    And I open the claim "Posters for the plant exchange"
    And I revise the amount to "30.00"
    Then I see the claim status "Revised"
    When I resubmit the claim
    Then I see the claim status "Submitted"
    When I sign in as "fern.officer"
    And I open the claim "Posters for the plant exchange"
    And I approve it
    Then I see the claim status "Approved"
    And Fern Society has spent exactly "30.00" more

  Scenario: An officer is blocked from approving their own expense
    Given the demo societies have been seeded
    When I sign in as "fern.officer"
    And I submit "Volunteer badges" for "12.00" with the print receipt
    And I approve it
    Then I see "You cannot approve your own claim"
    And I see the claim status "Submitted"
    And Fern Society has spent exactly "0.00" more

  Scenario: A second society cannot open another society's private receipt
    Given the demo societies have been seeded
    When I sign in as "orbit.officer"
    And I request the Fern poster receipt directly
    Then the response is not found
