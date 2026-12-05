module WritersBase
  class MisskeyEmojiSyncToolTest < TestCase
    def setup
      @tool = Tool.create('misskey_emoji_sync')
    end

    def test_description
      assert_kind_of(String, @tool.description)
    end

    # 未設定のキーで落ちない。Ginseng::Configは例外を投げるので、
    # 「告知しない」という正当な設定をエラーと取り違えないこと
    def test_setting_returns_nil_when_absent
      assert_nil(@tool.send(:setting, :nonexistent))
    end

    # originが無ければtootctlを組み立てる前に落とす。設定を忘れた機体で
    # 「毎日静かに何もしない」状態にならないようにする
    def test_execute_without_origin
      assert_raise(Ginseng::ConfigError) {@tool.exec} if @tool.send(:setting, :origin).blank?
    end

    def test_login_shell
      command = @tool.send(:login_command, ['bundle', 'check'])

      assert_match(/\Abash -lc /, command.to_s)
    end

    # webhookが無ければ--webhookを付けない（従来どおり告知しない）
    def test_tootctl_args_without_webhook
      args = @tool.send(:tootctl_args, 'https://misskey.example')

      assert_equal(['emoji', 'sync', 'https://misskey.example', '--no-dry-run'], args) if @tool.send(:setting, :webhook).blank?
    end

    # 出力の要点だけを拾う。初回同期の数百件のショートコードをログへ流さない
    def test_report_keeps_only_summary_lines
      stdout = [
        'Syncing custom emoji from misskey.example',
        '  copy fresh',
        'Copied 1, recategorized 0, removed 0 empty categories',
        'Posted announcement.',
      ].join("\n")

      assert_equal(
        ['Copied 1, recategorized 0, removed 0 empty categories', 'Posted announcement.'],
        @tool.send(:report, stdout),
      )
    end

    WEBHOOK = 'https://mulukhiya.example/mulukhiya/webhook/9f3c1b7e'.freeze

    STDOUT_WITH_DRAFTS = [
      'Syncing custom emoji from misskey.example',
      'Copied 2, recategorized 0, removed 0 empty categories',
      '',
      '--- announcement 1/2 ---',
      '新しい絵文字が届きました',
      ':a:',
      '--- end ---',
      '',
      '--- announcement 2/2 ---',
      '新しい絵文字が届きました',
      ':b:',
      '--- end ---',
      '',
    ].join("\n")

    class ResponseError < StandardError
      Response = Struct.new(:code)

      def response
        return Response.new(403)
      end
    end

    # 🔴 webhook URL をプロセスの引数に載せない（#127）。載せると同居する非 root
    # ユーザから ps で読める。tootctl には下書きを出させるだけ
    def test_tootctl_args_with_webhook
      config['/misskey_emoji_sync/webhook'] = WEBHOOK
      args = @tool.send(:tootctl_args, 'https://misskey.example')

      assert_equal(['emoji', 'sync', 'https://misskey.example', '--no-dry-run', '--announce'], args)
      assert_not_include(args, '--webhook')
      assert_not_match(/9f3c1b7e/, args.join(' '))
    end

    # ⚠⚠ マスクの接頭辞に当たらない URL は、ログの url: に素のまま出る（Codex P2）。
    # tootctl を走らせる前に設定エラーで止め、文面にも URL を出さない
    def test_unmasked_webhook
      config['/misskey_emoji_sync/origin'] = 'https://misskey.example'
      config['/misskey_emoji_sync/webhook'] = 'https://hooks.slack.example/services/T0/B0/9f3c1b7e'
      error = assert_raise(Ginseng::ConfigError) {@tool.exec}

      assert_not_match(/9f3c1b7e/, error.message)
    end

    # ⚠⚠ クエリだけ伏せられても、パスが素のままなら止める（Codex P2）
    def test_webhook_masked_only_in_query
      config['/misskey_emoji_sync/webhook'] = 'https://hooks.slack.example/services/T0/B0/9f3c1b7e?access_token=x'

      assert_false(@tool.send(:webhook_masked?))
    end

    def test_webhook_masked
      assert_true(@tool.send(:webhook_masked?)) if @tool.send(:setting, :webhook).blank?
      config['/misskey_emoji_sync/webhook'] = WEBHOOK

      assert_true(@tool.send(:webhook_masked?))
    end

    def test_drafts
      drafts = @tool.send(:drafts, STDOUT_WITH_DRAFTS)

      assert_equal(['announcement 1/2', 'announcement 2/2'], drafts.map {|v| v[:label]})
      assert_equal("新しい絵文字が届きました\n:a:", drafts.first[:text])
    end

    def test_drafts_without_announcement
      assert_equal([], @tool.send(:drafts, "Copied 0, recategorized 0, removed 0 empty categories\nNothing to announce.\n"))
    end

    def test_post_drafts
      posted = []
      @tool.define_singleton_method(:post_draft) {|text| posted.push(text)}
      result = {announced: 0, report: [], failure: []}
      @tool.send(:post_drafts, @tool.send(:drafts, STDOUT_WITH_DRAFTS), result)

      assert_equal(2, posted.size)
      assert_equal(2, result[:announced])
      assert_equal(['Posted announcement 1/2.', 'Posted announcement 2/2.'], result[:report])
      assert_equal([], result[:failure])
    end

    # ⚠⚠ tootctl の --webhook は投稿に失敗しても exit 0 で黙って消えていた。
    # こちらでは failure に積んで Sentry / Kuma へ届ける。⚠ 文面に URL を出さない
    def test_post_drafts_failure
      config['/misskey_emoji_sync/webhook'] = WEBHOOK
      @tool.define_singleton_method(:post_draft) {|_text| raise ResponseError, "Bad response 403 (#{WEBHOOK})"}
      result = {announced: 0, report: [], failure: []}
      @tool.send(:post_drafts, @tool.send(:drafts, STDOUT_WITH_DRAFTS), result)

      assert_equal(0, result[:announced])
      assert_equal(2, result[:failure].size)
      assert_equal('HTTP 403', result[:failure].first[:error])
      assert_true(@tool.instance_variable_set(:@result, result) && @tool.failed?)
      assert_not_match(/9f3c1b7e/, result.to_s)
    end

    # 告知するものが無い回は黙って成功する
    def test_announce_nothing
      result = {announced: 0, report: [], failure: []}
      @tool.send(:announce, "Copied 0, recategorized 0, removed 0 empty categories\nNothing to announce.\n", result)

      assert_equal(0, result[:announced])
      assert_equal([], result[:failure])
    end

    # ⚠⚠ 下書きも「Nothing to announce.」も無ければ、書式がずれて取りこぼしたと読む（#144）。
    # 同期は済んでいて次回は差分ゼロなので、ここで黙ると告知は二度と出ない
    def test_announce_unrecognized_output
      result = {announced: 0, report: [], failure: []}
      stdout = STDOUT_WITH_DRAFTS.gsub('--- end ---', '=== end ===')
      @tool.send(:announce, stdout, result)

      assert_equal(0, result[:announced])
      assert_equal(1, result[:failure].size)
      assert_true(@tool.instance_variable_set(:@result, result) && @tool.failed?)
    end

    # tootctl の実行結果の代わり。status は CommandLine と同じく Process::Status#to_i の生値
    FakeCommand = Struct.new(:stdout, :stderr, :status, :args) do
      def masked(text)
        return text
      end
    end

    def exec_with(command)
      config['/misskey_emoji_sync/origin'] = 'https://misskey.example'
      config['/misskey_emoji_sync/webhook'] = WEBHOOK
      posted = []
      @tool.define_singleton_method(:tootctl_command) {|_args, **_opts| command}
      @tool.define_singleton_method(:post_draft) {|text| posted.push(text)}
      @tool.body
      return [@tool.instance_variable_get(:@result), posted]
    end

    # ⚠⚠ 一部のコピーに失敗した回（pooza/mastodon#975 で exit 1）でも、出ている下書きは
    # 送ってから失敗として報告する（#157）。送らないと成功ぶんの告知は二度と出ない
    def test_exec_partial_failure
      stdout = STDOUT_WITH_DRAFTS.sub('Copied 2', "Failed to copy c: boom\nCopied 2")
      result, posted = exec_with(FakeCommand.new(stdout, "Failed to copy 1 emoji\n", 1 << 8, ['bash']))

      assert_equal(2, posted.size)
      assert_equal(2, result[:announced])
      assert_include(result[:report], 'Failed to copy c: boom')
      assert_equal([{error: 'Failed to copy 1 emoji'}], result[:failure])
      assert_true(@tool.failed?)
    end

    # 下書きの無い非ゼロ終了は取得の失敗。失敗は 1 件だけで、書式のずれ（#144）とは読まない
    def test_exec_fetch_failure
      result, posted = exec_with(FakeCommand.new('', "MisskeyEmojiSync::Error\n", 1 << 8, ['bash']))

      assert_equal([], posted)
      assert_equal(0, result[:announced])
      assert_equal([{error: 'MisskeyEmojiSync::Error'}], result[:failure])
    end

    def test_exec_success
      result, posted = exec_with(FakeCommand.new(STDOUT_WITH_DRAFTS, '', 0, ['bash']))

      assert_equal(2, posted.size)
      assert_equal([], result[:failure])
      assert_false(@tool.failed?)
    end

    # テスト時は exec しないので status が nil。失敗とは読まない
    def test_tootctl_failed
      assert_false(@tool.send(:tootctl_failed?, FakeCommand.new(nil, nil, nil, [])))
      assert_true(@tool.send(:tootctl_failed?, FakeCommand.new(nil, nil, 1 << 8, [])))
    end

    def test_post_error_without_response
      assert_equal('SocketError', @tool.send(:post_error, SocketError.new(WEBHOOK)))
    end
  end
end
