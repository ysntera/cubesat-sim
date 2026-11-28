classdef test_analysis < matlab.unittest.TestCase
    %TEST_ANALYSIS 解析スクリプト（日陰の集計・可視パス一覧）が正しく集計できるか確かめる
    %
    %   実行方法：results = runtests("tests/test_analysis.m")
    %   V-7 は設計書 10章「確かめ方」の番号。

    properties
        results   % 標準の設定（高度 550 km、LTAN 10:30、1日）の結果
    end

    methods (TestClassSetup)
        function setup_and_run(test_case)
            root_dir = fileparts(fileparts(mfilename("fullpath")));
            for folder = ["functions", "scripts", "models"]
                test_case.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root_dir, folder)));
            end
            evalin('base', 'define_buses');
            test_case.results = run_orbit_sim(init_params());
        end
    end

    methods (Test)
        function test_v7_pass_count_and_duration(test_case)
            % V-7：東京付近から1日に見えるパスは数回（3〜6回）、1回あたり数分〜10分程度
            MIN_COUNT = 3;  MAX_COUNT = 6;
            MAX_DURATION_MIN = 12;
            passes = analyze_passes(test_case.results);
            test_case.verifyGreaterThanOrEqual(passes.count, MIN_COUNT);
            test_case.verifyLessThanOrEqual(passes.count, MAX_COUNT);
            test_case.verifyLessThanOrEqual(max(passes.table.duration_min), MAX_DURATION_MIN, ...
                "1回のパスが長すぎます");
        end

        function test_pass_table_consistency(test_case)
            % 見え終わりは見え始めより後、最大仰角は最低仰角（10°）以上、90° 以下
            passes = analyze_passes(test_case.results);
            tbl = passes.table;
            test_case.verifyTrue(all(tbl.end_utc > tbl.start_utc));
            test_case.verifyTrue(all(tbl.max_elevation_deg >= 10 & tbl.max_elevation_deg <= 90));
            test_case.verifyEqual(passes.total_min, sum(tbl.duration_min), "AbsTol", 1e-9);
        end

        function test_eclipse_summary(test_case)
            % 日陰率は、1周の日陰時間 ÷ 周期 とだいたい同じになる
            eclipse = analyze_eclipse(test_case.results);
            period_min = test_case.results.params.orbit.period_s / 60;
            test_case.verifyEqual(eclipse.ratio_pct, 100 * eclipse.mean_duration_min / period_min, ...
                "AbsTol", 1.0);
            test_case.verifyEqual(eclipse.theory_max_min, 35.6, "AbsTol", 0.05, ...
                "理論上の最大値が設計書 4.2節の 35.6 分と合いません");
        end

        function test_sweep_small(test_case)
            % 高度の比較：2通りだけ実行して、表の形と「高いほど周期が長い」を確かめる
            sweep = run_altitude_sweep("altitudes_km", [500, 600], "show_plot", false);
            test_case.verifySize(sweep.table, [2, 7]);
            test_case.verifyGreaterThan(sweep.table.period_min(2), sweep.table.period_min(1));
        end
    end
end
