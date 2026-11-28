classdef test_aerospace_compare < matlab.unittest.TestCase
    %TEST_AEROSPACE_COMPARE 自作の計算を、Aerospace 系の専用機能と比べる（設計書 10章 V-8・V-9）
    %
    %   実行方法：results = runtests("tests/test_aerospace_compare.m")
    %   Aerospace Toolbox / Blockset がない環境では、テストは「飛ばした」扱いになる（失敗にはならない）。

    methods (TestClassSetup)
        function setup_paths_and_buses(test_case)
            root_dir = fileparts(fileparts(mfilename("fullpath")));
            for folder = ["functions", "scripts", "models"]
                test_case.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(root_dir, folder)));
            end
            evalin('base', 'define_buses');
        end
    end

    methods (Test)
        function test_v8_orbit_propagator(test_case)
            % V-8：自作の軌道計算と Orbit Propagator（J2 あり）の位置の差が、1日で数 km 以内
            MAX_DIFF_KM = 5;
            test_case.assumeTrue(license('test', 'Aerospace_Blockset') && ~isempty(ver('aeroblks')), ...
                "Aerospace Blockset がないので飛ばします");
            comparison = compare_orbit_propagator("show_plot", false);
            test_case.verifyLessThan(comparison.max_diff_km, MAX_DIFF_KM, ...
                sprintf("位置の差が最大 %.2f km です", comparison.max_diff_km));
        end

        function test_v9_access_intervals(test_case)
            % V-9：自作の可視判定と access 関数の見え始め・見え終わりの差が、数十秒以内
            MAX_DIFF_S = 30;
            test_case.assumeTrue(license('test', 'Aerospace_Toolbox') && exist('satelliteScenario', 'file') > 0, ...
                "Aerospace Toolbox がないので飛ばします");
            scenario = show_satellite_scenario(run_orbit_sim(init_params()), "show_viewer", false);
            matched = ~isnan(scenario.start_diff_s);
            test_case.assertTrue(any(matched), "access と組み合わせられるパスがありませんでした");
            test_case.verifyLessThan(max(abs([scenario.start_diff_s(matched); scenario.end_diff_s(matched)])), ...
                MAX_DIFF_S);
        end
    end
end
