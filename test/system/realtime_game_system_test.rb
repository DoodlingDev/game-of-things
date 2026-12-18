require "application_system_test_case"

class RealtimeGameSystemTest < ApplicationSystemTestCase
  test "connected players watch the whole game without refreshing" do
    question = Question.create!(body: "Who is most likely to adopt a raccoon?")

    using_session(:ada) do
      visit root_path
      fill_in "Game name", with: "Friday crew"
      fill_in "Your name", with: "Ada"
      click_button "Create game"

      assert_text "Lobby"
      code = Game.last.code

      using_session(:grace) do
        visit game_path(code)
        fill_in "Your name", with: "Grace"
        click_button "Join game"

        using_session(:ada) do
          # Ada's lobby updates live when Grace joins — no refresh
          assert_text "Grace"

          select "Ada", from: "First guesser"
          click_button "Start game"
        end

        # Grace's board flips to the answering phase live
        assert_text question.body
        assert_text "Guesser: Ada"
        assert_text "0 of 1 answered"

        fill_in "Your secret answer", with: "Grace was here"
        click_button "Submit answer"

        # The only answer needed the round, so Grace now watches the guess
        assert_selector ".watch-list"

        using_session(:ada) do
          assert_text "Grace was here"
          assert_text "0 of 1 revealed"

          find(".guess-row select").select "Grace"
          click_button "Submit guesses"
        end

        # Both players see round 2 live, with the guesser rotated to Grace
        assert_text "ROUND 2"
        assert_text "Guesser: Grace"

        using_session(:ada) do
          assert_text "ROUND 2"
          click_button "End game"
        end

        assert_text "Final stats"
        assert_text "solved in 1 guess"
      end
    end
  end

  test "a draft answer survives other players' live board updates" do
    Question.create!(body: "Who is most likely to talk to plants?")

    using_session(:ada) do
      visit root_path
      fill_in "Game name", with: "Friday crew"
      fill_in "Your name", with: "Ada"
      click_button "Create game"
      assert_text "Lobby"
      code = Game.last.code

      using_session(:grace) do
        visit game_path(code)
        fill_in "Your name", with: "Grace"
        click_button "Join game"

        using_session(:cy) do
          visit game_path(code)
          fill_in "Your name", with: "Cy"
          click_button "Join game"
        end

        using_session(:ada) do
          select "Ada", from: "First guesser"
          click_button "Start game"
        end

        using_session(:grace) do
          fill_in "Your secret answer", with: "half an answer"

          using_session(:cy) do
            fill_in "Your secret answer", with: "Cy was here"
            click_button "Submit answer"
          end

          # Cy's submit replaces Grace's board live...
          assert_text "1 of 2 answered"
          # ...and her half-typed answer survives the replacement
          assert_equal "half an answer", find("textarea").value

          fill_in "Your secret answer", with: "half an answer, finished"
          click_button "Submit answer"
        end
      end
    end
  end

  test "the guesser's picks appear on other players' boards live" do
    Question.create!(body: "Who is most likely to narrate their life?")

    using_session(:ada) do
      visit root_path
      fill_in "Game name", with: "Friday crew"
      fill_in "Your name", with: "Ada"
      click_button "Create game"
      assert_text "Lobby"
      code = Game.last.code

      using_session(:grace) do
        visit game_path(code)
        fill_in "Your name", with: "Grace"
        click_button "Join game"

        using_session(:ada) do
          select "Ada", from: "First guesser"
          click_button "Start game"
        end

        fill_in "Your secret answer", with: "Grace was here"
        click_button "Submit answer"

        # Grace's board is now the watch view, no picks yet
        assert_selector ".watch-list"
        assert_no_selector ".watch-list p"

        using_session(:ada) do
          find(".guess-row select").select "Grace"
        end

        # Her board updates as the guesser chooses, before any submit
        assert_text "Ada thinks Grace gave this response"
      end
    end
  end

  test "wrong guesses bounce back and the guesser keeps going, live" do
    Question.create!(body: "Who is most likely to lose a knife fight?")

    using_session(:ada) do
      visit root_path
      fill_in "Game name", with: "Rivals"
      fill_in "Your name", with: "Ada"
      click_button "Create game"
      assert_text "Lobby"

      code = Game.last.code

      using_session(:grace) do
        visit game_path(code)
        fill_in "Your name", with: "Grace"
        click_button "Join game"

        using_session(:cy) do
          visit game_path(code)
          fill_in "Your name", with: "Cy"
          click_button "Join game"
        end
      end

      using_session(:ada) do
        select "Ada", from: "First guesser"
        click_button "Start game"
        assert_text "You are the guesser"
      end

      using_session(:grace) do
        assert_text "0 of 2 answered"
        fill_in "Your secret answer", with: "Grace was here"
        click_button "Submit answer"
        # Grace answered first: she waits while Cy (and the guesser) finish
        assert_text "Your answer is in. Waiting for the others"
      end

      using_session(:cy) do
        assert_text "1 of 2 answered"
        fill_in "Your secret answer", with: "Cy was here"
        click_button "Submit answer"
        # Cy's answer completes the round, which flips straight to guessing
        assert_selector ".watch-list"
      end

      using_session(:ada) do
        assert_text "Grace was here"
        assert_text "Cy was here"

        # Guess both wrong on purpose
        all(".guess-row").each do |row|
          row.find("select").select(row.find("blockquote").text == "Grace was here" ? "Cy" : "Grace")
        end
        click_button "Submit guesses"

        # A bounce-back board looks identical to the old one except the guess
        # selects reset to their blank option. Wait for that marker before
        # touching the form, or the late replacement stales the elements.
        assert_selector ".guess-row select option[value='']:checked", count: 2

        # Bounce-back: still guessing, both answers still on the table
        assert_selector ".guess-row", count: 2
        assert_text "0 of 2 revealed"
      end

      using_session(:ada) do
        all(".guess-row").each do |row|
          row.find("select").select(row.find("blockquote").text == "Grace was here" ? "Grace" : "Cy")
        end
        click_button "Submit guesses"
      end

      # Round 2 starts live with the guesser rotated to Grace
      using_session(:grace) do
        assert_text "ROUND 2"
        assert_text "You are the guesser"
      end

      using_session(:ada) do
        assert_text "ROUND 2"
        assert_text "Guesser: Grace"
      end
    end
  end
end