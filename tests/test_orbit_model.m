classdef test_orbit_model < matlab.unittest.TestCase
    %TEST_ORBIT_MODEL Simulink モデル cubesat_orbit_sim を実際に動かし、計算がおかしくないか確かめる
    %
    %   実行方法（MATLAB のコマンドウィンドウで）：
    %     results = runtests("tests/test_orbit_model.m")
    %
    %   設計書 10章の V-2〜V-6 を確かめる（30日分の計算を含むので、1分ほどかかる）。

    properties (Constant)
        SECONDS_PER_DAY = 86400;
        MIN_PER_S = 1 / 60;
    end

    properties
        default_results   % 標準の設定（高度 550 km、LTAN 10:30、1日、J2 あり）の結果
    end

    methods (TestClassSetup)
        function setup_paths_and_buses(test_case)
            % プロジェクトを開かずに実行しても動くよう、パスを一時的に足す
            root_dir = fileparts(fileparts(mfilename("fullpath")));
            for folder = ["functions", "scripts", "models"]
                test_case.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root_dir, folder)));
            end
            % バスの定義はベースワークスペースに必要
            evalin('base', 'define_buses');
        end

        function run_default_case(test_case)
            % いくつかのテストで共通に使う、標準の設定の結果を1回だけ計算しておく
            test_case.default_results = run_orbit_sim(init_params());
        end
    end

    methods (Test)
        function test_v2_energy_conservation(test_case)
            % V-2：J2 なし（二体問題だけ）なら、力学的エネルギー（運動＋位置）は一定のはず。
            %      1日計算して、相対変化が 1e-6 以下なら積分が正しくできている
            MAX_REL_CHANGE = 1e-6;
            params = init_params("use_j2", false);
            res = run_orbit_sim(params);
            speed = vecnorm(res.v_eci, 2, 2);
            radius = vecnorm(res.r_eci, 2, 2);
            energy = speed.^2 / 2 - params.const.mu ./ radius;      % 単位質量あたり [J/kg]
            rel_change = max(abs(energy - energy(1))) / abs(energy(1));
            test_case.verifyLessThan(rel_change, MAX_REL_CHANGE, ...
                sprintf("エネルギーの相対変化が %.2e で、目安の 1e-6 を超えています", rel_change));
        end

        function test_v3_sso_raan_rate(test_case)
            % V-3：J2 ありで30日計算すると、軌道面（昇交点赤経）が 1日に約 +0.9856° 回る
            EXPECTED_DEG_PER_DAY = 0.9856;
            TOLERANCE_DEG_PER_DAY = 0.05;
            NUM_DAYS = 30;
            LOG_INTERVAL_S = 60;     % 30日分なので、ログは60秒ごとで十分
            params = init_params("duration_s", NUM_DAYS * test_case.SECONDS_PER_DAY, ...
                "log_interval_s", LOG_INTERVAL_S);
            res = run_orbit_sim(params);
            raan_deg = rad2deg(unwrap(raan_from_state(res.r_eci, res.v_eci)));
            time_day = res.time_s / test_case.SECONDS_PER_DAY;
            fit = polyfit(time_day, raan_deg, 1);    % 直線をあてはめ、傾き（°/日）を求める
            test_case.verifyEqual(fit(1), EXPECTED_DEG_PER_DAY, "AbsTol", TOLERANCE_DEG_PER_DAY, ...
                sprintf("昇交点赤経の回る速さが %.4f °/日 です", fit(1)));
        end

        function test_v4_altitude_stays_near_550km(test_case)
            % V-4：円軌道なので、高度は 550 km からあまり変わらない。
            %      J2 による周期的な揺れ（数 km）があるので、10 km 以内を目安にする
            NOMINAL_ALT_M = 550e3;
            TOLERANCE_M = 10e3;
            alt = test_case.default_results.alt;
            test_case.verifyLessThan(max(abs(alt - NOMINAL_ALT_M)), TOLERANCE_M, ...
                sprintf("高度が %.1f〜%.1f km の範囲で変化しています", min(alt) / 1e3, max(alt) / 1e3));
        end

        function test_v5_eclipse_duration_ltan_1030(test_case)
            % V-5：LTAN 10:30 での1周あたりの日陰時間は約 30〜36 分で、
            %      理論上の最大値 35.6 分（太陽が軌道面内にあるとき）を超えない
            MIN_ECLIPSE_MIN = 30;
            MAX_ECLIPSE_MIN = 35.6;
            % 日陰の始まり・終わりは 10 s ごとのログから求めるので、最大 10 s（≈0.17 分）の誤差を許す
            LOG_TOLERANCE_MIN = test_case.default_results.params.sim.log_interval_s * test_case.MIN_PER_S;
            durations_min = full_orbit_eclipses(test_case.default_results) * test_case.MIN_PER_S;
            test_case.assertNotEmpty(durations_min, "日陰が1回も見つかりませんでした");
            test_case.verifyGreaterThanOrEqual(min(durations_min), MIN_ECLIPSE_MIN);
            test_case.verifyLessThanOrEqual(max(durations_min), MAX_ECLIPSE_MIN + LOG_TOLERANCE_MIN, ...
                sprintf("日陰時間の最大が %.2f 分で、35.6 分を超えています", max(durations_min)));
        end

        function test_v6_dawn_dusk_has_less_eclipse(test_case)
            % V-6：LTAN 6:00（ドーン・ダスク軌道）では、10:30 より日陰がずっと短い（季節によっては 0）
            MAX_RATIO = 0.5;   % 「大幅に短い」＝ 10:30 の半分未満を目安にする
            res_dawn_dusk = run_orbit_sim(init_params("ltan_hours", 6));
            eclipse_1030 = sum(1 - test_case.default_results.in_sunlight);
            eclipse_0600 = sum(1 - res_dawn_dusk.in_sunlight);
            test_case.verifyLessThan(eclipse_0600, MAX_RATIO * eclipse_1030, ...
                sprintf("LTAN 6:00 の日陰が、10:30 の %.0f %% あります", 100 * eclipse_0600 / eclipse_1030));
        end

        function test_attitude_quaternion_is_unit(test_case)
            % 姿勢のクォータニオンは、大きさがいつも 1 になっているはず
            q_norm = vecnorm(test_case.default_results.q, 2, 2);
            test_case.verifyEqual(q_norm, ones(size(q_norm)), "AbsTol", 1e-12);
        end
    end
end

% ---- 補助関数 ----
function durations_s = full_orbit_eclipses(res)
% 日陰の区間のうち、計算の最初・最後で途中から始まった（途中で切れた）ものを除いて、長さを返す
intervals = find_intervals(res.time_s, 1 - res.in_sunlight, 0.5);
is_complete = intervals(:, 1) > res.time_s(1) & intervals(:, 2) < res.time_s(end);
durations_s = diff(intervals(is_complete, :), 1, 2);
end
