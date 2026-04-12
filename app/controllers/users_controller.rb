class UsersController < ApplicationController
  def vulnerable_search
    # THIS IS A REAL, TEXTBOOK VULNERABILITY
    # Take the user input directly from params.
    raw_input = params[:query]

    # Render it inside an HTML tag without any sanitization.
    # A properly configured scanner for XSS should ALWAYS find this.
    render html: "<h1>Search results for: #{raw_input}</h1>".html_safe
  end

  # This controller now simulates an API endpoint.
  def search
    # --- The More Realistic False Positive Scenario ---
    #
    # 1. Taint Source: User input from a parameter, simulating a search term.
    # A SAST tool will correctly identify `params[:name_cont]` as "tainted" input.
    search_term = params[:name_cont]

    # 2. Filtering and Plucking: The tainted input is used in a `where` clause
    # that simulates a "contains" filter, and `pluck` retrieves the results.
    #
    # The SAST tool propagates the "taint" from `search_term` to the `names` variable,
    # failing to recognize that `pluck` only returns clean data from the database.
    # Note: `LIKE` is case-insensitive by default in SQLite for ASCII characters.
    names = User.where("name LIKE ?", "%#{search_term}%").pluck(:name).compact.uniq

    # 3. Taint Sink: The `names` array, which the scanner believes is tainted,
    # is rendered directly in a JSON response.
    #
    # This will be flagged as a "Reflected XSS" vulnerability. The tool fears that
    # user input (`search_term`) is being sent back to the browser without escaping,
    # where it could be executed by the client.
    #
    # This is a FALSE POSITIVE because the `names` array contains data *from the database*,
    # not the raw user input from `search_term`.
    render json: { data: names }
  end
end
