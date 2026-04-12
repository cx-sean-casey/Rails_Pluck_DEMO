# Rails Pluck False Positive Demo (XSS Scenario)

This project is designed to demonstrate a scenario where a Static Application Security Testing (SAST) tool, like Checkmarx, may report a false positive **Reflected XSS (Cross-Site Scripting)** vulnerability.

This updated example more closely matches a real-world API endpoint where data is filtered and rendered as JSON.

## The Scenario

The core of the demonstration is in `app/controllers/users_controller.rb`:

```ruby
class UsersController < ApplicationController
  def search
    # 1. Taint Source: User input from a parameter.
    search_term = params[:name_cont]

    # 2. Filtering and Plucking.
    names = User.where("name LIKE ?", "%#{search_term}%").pluck(:name).compact.uniq

    # 3. Taint Sink: The data is rendered in a JSON response.
    render json: { data: names }
  end
end
```

A SAST scanner will likely reason:
1. `params[:name_cont]` is tainted user input.
2. The `names` variable is derived from this tainted input, so it is also tainted.
3. The tainted `names` variable is sent in the HTTP response via the `render json` call (the "sink").
4. This could be interpreted by a client and injected into the DOM, leading to XSS.

This finding is a **false positive** because the `where` clause and the `pluck` method ensure that the values in the `names` array are strings that **already exist in the database**. The raw user input from `params[:name_cont]` is never sent back to the user.

## Setup and Usage

1. **Prerequisites:**
   - Ruby
   - Bundler
   - Rails

2. **Installation & Database:**
   If you haven't already, run the setup commands from the project root (`rails_pluck_demo`):
   ```bash
   bundle install
   rails db:migrate
   rails db:seed
   ```

3. **Run the Server:**
   ```bash
   # Start the Rails server
   rails server
   ```

4. **Trigger the Code:**
   Open your browser or use a tool like `curl` to access the API endpoint. Notice the parameter is now `name_cont` to simulate a "contains" filter.

   [http://localhost:3000/search?name_cont=lice](http://localhost:3000/search?name_cont=lice)

   The application will find the user "Alice", and the server will respond with the following JSON:
   ```json
   {
     "data": [
       "Alice"
     ]
   }
   ```
