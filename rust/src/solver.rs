use serde::{Deserialize, Serialize};

pub fn format_num(n: f64) -> String {
    if n == 0.0 || n.abs() < 1e-10 {
        return "0".to_string();
    }
    let rounded = (n * 10000.0).round() / 10000.0;
    if (rounded.fract()).abs() < 1e-10 {
        format!("{}", rounded as i64)
    } else {
        let s = format!("{rounded:.4}");
        s.trim_end_matches('0').trim_end_matches('.').to_string()
    }
}

pub fn wrap_negative(n: f64) -> String {
    if n < 0.0 {
        format!("({})", format_num(n))
    } else {
        format_num(n)
    }
}

pub fn parse_input_num(val: &str) -> Option<f64> {
    let normalized = val.replace(',', ".").trim().to_string();
    if normalized.is_empty() || normalized == "-" || normalized == "." {
        return None;
    }
    normalized.parse::<f64>().ok().filter(|v| v.is_finite())
}

fn format_factor_term(root: f64) -> String {
    if root.abs() < 1e-10 {
        return "x".to_string();
    }
    if root > 0.0 {
        format!("(x − {})", format_num(root))
    } else {
        format!("(x + {})", format_num(root.abs()))
    }
}

pub fn format_factorization(a: f64, x1: f64, x2: f64, same_root: bool) -> String {
    let lead = if (a - 1.0).abs() < 1e-10 {
        String::new()
    } else if (a + 1.0).abs() < 1e-10 {
        "−".to_string()
    } else {
        format_num(a)
    };
    if same_root {
        if x1.abs() < 1e-10 {
            format!("{lead}x²")
        } else {
            format!("{lead}{}²", format_factor_term(x1))
        }
    } else {
        format!("{lead}{}{}", format_factor_term(x1), format_factor_term(x2))
    }
}

pub fn format_equation(a: f64, b: f64, c: f64) -> String {
    let mut parts: Vec<String> = Vec::new();
    if a != 0.0 {
        if (a - 1.0).abs() < 1e-10 {
            parts.push("x²".to_string());
        } else if (a + 1.0).abs() < 1e-10 {
            parts.push("−x²".to_string());
        } else {
            parts.push(format!("{}x²", format_num(a)));
        }
    }
    if b != 0.0 {
        let sign = if b > 0.0 {
            if parts.is_empty() { "" } else { " + " }
        } else if parts.is_empty() {
            "−"
        } else {
            " − "
        };
        let abs_b = b.abs();
        let coeff = if (abs_b - 1.0).abs() < 1e-10 {
            String::new()
        } else {
            format_num(abs_b)
        };
        parts.push(format!("{sign}{coeff}x"));
    }
    if c != 0.0 || parts.is_empty() {
        let sign = if c >= 0.0 {
            if parts.is_empty() { "" } else { " + " }
        } else if parts.is_empty() {
            "−"
        } else {
            " − "
        };
        parts.push(format!("{sign}{}", format_num(c.abs())));
    }
    format!("{} = 0", parts.join(""))
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct QuadraticSolveResult {
    pub valid: bool,
    pub kind: String, // "invalid" | "degenerate_inf" | "degenerate_none" | "linear" | "two" | "one" | "complex"
    pub equation: String,
    pub a: f64,
    pub b: f64,
    pub c: f64,
    pub b_sq: f64,
    pub four_ac: f64,
    pub discriminant: f64,
    pub sqrt_d: f64,
    pub is_even_b: bool,
    pub k: f64,
    pub d1: f64,
    pub x1: f64,
    pub x2: f64,
    pub real_part: f64,
    pub imag_part: f64,
    pub sum_roots: f64,
    pub prod_roots: f64,
    pub vieta_sum_target: f64,
    pub vieta_prod_target: f64,
    pub vieta_ok: bool,
    pub factorization: String,
    pub vertex_x: f64,
    pub vertex_y: f64,
}

impl Default for QuadraticSolveResult {
    fn default() -> Self {
        Self {
            valid: false,
            kind: "invalid".into(),
            equation: String::new(),
            a: 0.0,
            b: 0.0,
            c: 0.0,
            b_sq: 0.0,
            four_ac: 0.0,
            discriminant: 0.0,
            sqrt_d: 0.0,
            is_even_b: false,
            k: 0.0,
            d1: 0.0,
            x1: 0.0,
            x2: 0.0,
            real_part: 0.0,
            imag_part: 0.0,
            sum_roots: 0.0,
            prod_roots: 0.0,
            vieta_sum_target: 0.0,
            vieta_prod_target: 0.0,
            vieta_ok: false,
            factorization: String::new(),
            vertex_x: 0.0,
            vertex_y: 0.0,
        }
    }
}

pub fn solve_quadratic(a_str: &str, b_str: &str, c_str: &str) -> QuadraticSolveResult {
    let (Some(a), Some(b), Some(c)) = (
        parse_input_num(a_str),
        parse_input_num(b_str),
        parse_input_num(c_str),
    ) else {
        return QuadraticSolveResult::default();
    };

    let equation = format_equation(a, b, c);
    if a == 0.0 {
        if b == 0.0 {
            return QuadraticSolveResult {
                valid: true,
                kind: if c == 0.0 {
                    "degenerate_inf".into()
                } else {
                    "degenerate_none".into()
                },
                equation,
                a,
                b,
                c,
                ..Default::default()
            };
        }
        let x = -c / b;
        return QuadraticSolveResult {
            valid: true,
            kind: "linear".into(),
            equation,
            a,
            b,
            c,
            x1: x,
            ..Default::default()
        };
    }

    let b_sq = b * b;
    let four_ac = 4.0 * a * c;
    let d = b_sq - four_ac;
    let is_even_b = b.fract() == 0.0 && (b as i64) % 2 == 0;
    let k = b / 2.0;
    let d1 = k * k - a * c;
    let vertex_x = -b / (2.0 * a);
    let vertex_y = a * vertex_x * vertex_x + b * vertex_x + c;

    if d > 0.0 {
        let sqrt_d = d.sqrt();
        let x1 = (-b - sqrt_d) / (2.0 * a);
        let x2 = (-b + sqrt_d) / (2.0 * a);
        let sum_roots = x1 + x2;
        let prod_roots = x1 * x2;
        let vieta_sum_target = -b / a;
        let vieta_prod_target = c / a;
        let vieta_ok = (sum_roots - vieta_sum_target).abs() < 1e-6
            && (prod_roots - vieta_prod_target).abs() < 1e-6;
        return QuadraticSolveResult {
            valid: true,
            kind: "two".into(),
            equation,
            a,
            b,
            c,
            b_sq,
            four_ac,
            discriminant: d,
            sqrt_d,
            is_even_b,
            k,
            d1,
            x1,
            x2,
            real_part: 0.0,
            imag_part: 0.0,
            sum_roots,
            prod_roots,
            vieta_sum_target,
            vieta_prod_target,
            vieta_ok,
            factorization: format_factorization(a, x1, x2, false),
            vertex_x,
            vertex_y,
        };
    }

    if d == 0.0 {
        let x = -b / (2.0 * a);
        let sum_roots = x + x;
        let prod_roots = x * x;
        let vieta_sum_target = -b / a;
        let vieta_prod_target = c / a;
        let vieta_ok = (sum_roots - vieta_sum_target).abs() < 1e-6
            && (prod_roots - vieta_prod_target).abs() < 1e-6;
        return QuadraticSolveResult {
            valid: true,
            kind: "one".into(),
            equation,
            a,
            b,
            c,
            b_sq,
            four_ac,
            discriminant: d,
            sqrt_d: 0.0,
            is_even_b,
            k,
            d1,
            x1: x,
            x2: x,
            real_part: 0.0,
            imag_part: 0.0,
            sum_roots,
            prod_roots,
            vieta_sum_target,
            vieta_prod_target,
            vieta_ok,
            factorization: format_factorization(a, x, x, true),
            vertex_x,
            vertex_y,
        };
    }

    let abs_sqrt_d = d.abs().sqrt();
    let real_part = -b / (2.0 * a);
    let imag_part = abs_sqrt_d / (2.0 * a).abs();
    QuadraticSolveResult {
        valid: true,
        kind: "complex".into(),
        equation,
        a,
        b,
        c,
        b_sq,
        four_ac,
        discriminant: d,
        sqrt_d: 0.0,
        is_even_b,
        k,
        d1,
        x1: 0.0,
        x2: 0.0,
        real_part,
        imag_part,
        sum_roots: 0.0,
        prod_roots: 0.0,
        vieta_sum_target: 0.0,
        vieta_prod_target: 0.0,
        vieta_ok: false,
        factorization: String::new(),
        vertex_x,
        vertex_y,
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct VietaReverseResult {
    pub valid: bool,
    pub x1: f64,
    pub x2: f64,
    pub a: f64,
    pub sum: f64,
    pub prod: f64,
    pub b: f64,
    pub c: f64,
    pub monic_equation: String,
    pub scaled_equation: String,
}

pub fn solve_vieta_reverse(x1_str: &str, x2_str: &str, a_str: &str) -> VietaReverseResult {
    let (Some(x1), Some(x2), Some(a)) = (
        parse_input_num(x1_str),
        parse_input_num(x2_str),
        parse_input_num(a_str),
    ) else {
        return VietaReverseResult {
            valid: false,
            x1: 0.0,
            x2: 0.0,
            a: 0.0,
            sum: 0.0,
            prod: 0.0,
            b: 0.0,
            c: 0.0,
            monic_equation: String::new(),
            scaled_equation: String::new(),
        };
    };
    if a == 0.0 {
        return VietaReverseResult {
            valid: false,
            x1,
            x2,
            a,
            sum: 0.0,
            prod: 0.0,
            b: 0.0,
            c: 0.0,
            monic_equation: String::new(),
            scaled_equation: String::new(),
        };
    }
    let sum = x1 + x2;
    let prod = x1 * x2;
    let b = -a * sum;
    let c = a * prod;
    VietaReverseResult {
        valid: true,
        x1,
        x2,
        a,
        sum,
        prod,
        b,
        c,
        monic_equation: format_equation(1.0, -sum, prod),
        scaled_equation: format_equation(a, b, c),
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct LinearSolveResult {
    pub valid: bool,
    pub degenerate: bool,
    pub infinite: bool,
    pub k: f64,
    pub b: f64,
    pub c: f64,
    pub rhs: f64,
    pub x: f64,
}

pub fn solve_linear(k_str: &str, b_str: &str, c_str: &str) -> LinearSolveResult {
    let (Some(k), Some(b), Some(c)) = (
        parse_input_num(k_str),
        parse_input_num(b_str),
        parse_input_num(c_str),
    ) else {
        return LinearSolveResult {
            valid: false,
            degenerate: false,
            infinite: false,
            k: 0.0,
            b: 0.0,
            c: 0.0,
            rhs: 0.0,
            x: 0.0,
        };
    };
    let rhs = c - b;
    if k == 0.0 {
        return LinearSolveResult {
            valid: true,
            degenerate: true,
            infinite: rhs == 0.0,
            k,
            b,
            c,
            rhs,
            x: 0.0,
        };
    }
    LinearSolveResult {
        valid: true,
        degenerate: false,
        infinite: false,
        k,
        b,
        c,
        rhs,
        x: rhs / k,
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct PercentCalcResult {
    pub valid: bool,
    pub zero_error: bool,
    pub mode: String, // "of" | "whole" | "change"
    pub v1: f64,
    pub v2: f64,
    pub result: f64,
    pub plus_val: f64,
    pub minus_val: f64,
    pub delta: f64,
}

pub fn solve_percent(mode: &str, val1_str: &str, val2_str: &str) -> PercentCalcResult {
    let (Some(v1), Some(v2)) = (parse_input_num(val1_str), parse_input_num(val2_str)) else {
        return PercentCalcResult {
            valid: false,
            zero_error: false,
            mode: mode.to_string(),
            v1: 0.0,
            v2: 0.0,
            result: 0.0,
            plus_val: 0.0,
            minus_val: 0.0,
            delta: 0.0,
        };
    };
    match mode {
        "of" => PercentCalcResult {
            valid: true,
            zero_error: false,
            mode: "of".into(),
            v1,
            v2,
            result: (v2 * v1) / 100.0,
            plus_val: 0.0,
            minus_val: 0.0,
            delta: 0.0,
        },
        "whole" => {
            if v1 == 0.0 {
                PercentCalcResult {
                    valid: true,
                    zero_error: true,
                    mode: "whole".into(),
                    v1,
                    v2,
                    result: 0.0,
                    plus_val: 0.0,
                    minus_val: 0.0,
                    delta: 0.0,
                }
            } else {
                PercentCalcResult {
                    valid: true,
                    zero_error: false,
                    mode: "whole".into(),
                    v1,
                    v2,
                    result: (v2 * 100.0) / v1,
                    plus_val: 0.0,
                    minus_val: 0.0,
                    delta: 0.0,
                }
            }
        }
        _ => {
            let plus_val = v2 * (1.0 + v1 / 100.0);
            let minus_val = v2 * (1.0 - v1 / 100.0);
            let delta = (v2 * v1) / 100.0;
            PercentCalcResult {
                valid: true,
                zero_error: false,
                mode: "change".into(),
                v1,
                v2,
                result: plus_val,
                plus_val,
                minus_val,
                delta,
            }
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct ProportionCalcResult {
    pub valid: bool,
    pub zero_a: bool,
    pub a: f64,
    pub b: f64,
    pub c: f64,
    pub x: f64,
}

pub fn solve_proportion(a_str: &str, b_str: &str, c_str: &str) -> ProportionCalcResult {
    let (Some(a), Some(b), Some(c)) = (
        parse_input_num(a_str),
        parse_input_num(b_str),
        parse_input_num(c_str),
    ) else {
        return ProportionCalcResult {
            valid: false,
            zero_a: false,
            a: 0.0,
            b: 0.0,
            c: 0.0,
            x: 0.0,
        };
    };
    if a == 0.0 {
        return ProportionCalcResult {
            valid: true,
            zero_a: true,
            a,
            b,
            c,
            x: 0.0,
        };
    }
    ProportionCalcResult {
        valid: true,
        zero_a: false,
        a,
        b,
        c,
        x: (b * c) / a,
    }
}

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
#[serde(rename_all = "camelCase")]
pub struct AverageCalcResult {
    pub valid: bool,
    pub count: i32,
    pub sum: f64,
    pub mean: f64,
    pub median: f64,
    pub min: f64,
    pub max: f64,
}

pub fn solve_average(input: &str) -> AverageCalcResult {
    let tokens: Vec<&str> = input
        .split(|c: char| c.is_whitespace() || c == ',' || c == ';')
        .filter(|s| !s.is_empty())
        .collect();
    if tokens.is_empty() {
        return AverageCalcResult {
            valid: false,
            count: 0,
            sum: 0.0,
            mean: 0.0,
            median: 0.0,
            min: 0.0,
            max: 0.0,
        };
    }
    let mut nums: Vec<f64> = Vec::with_capacity(tokens.len());
    for tok in tokens {
        match tok.parse::<f64>() {
            Ok(v) if v.is_finite() => nums.push(v),
            _ => {
                return AverageCalcResult {
                    valid: false,
                    count: 0,
                    sum: 0.0,
                    mean: 0.0,
                    median: 0.0,
                    min: 0.0,
                    max: 0.0,
                }
            }
        }
    }
    let sum: f64 = nums.iter().sum();
    let count = nums.len();
    let mean = sum / count as f64;
    nums.sort_by(|a, b| a.partial_cmp(b).unwrap_or(std::cmp::Ordering::Equal));
    let mid = count / 2;
    let median = if count % 2 == 0 {
        (nums[mid - 1] + nums[mid]) / 2.0
    } else {
        nums[mid]
    };
    AverageCalcResult {
        valid: true,
        count: count as i32,
        sum,
        mean,
        median,
        min: nums[0],
        max: nums[count - 1],
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_quadratic_two_roots_and_vieta() {
        let res = solve_quadratic("1", "-5", "6");
        assert!(res.valid);
        assert_eq!(res.kind, "two");
        assert_eq!(res.equation, "x² − 5x + 6 = 0");
        assert!((res.discriminant - 1.0).abs() < 1e-9);
        assert!((res.x1 - 2.0).abs() < 1e-9);
        assert!((res.x2 - 3.0).abs() < 1e-9);
        assert!(res.vieta_ok);
        assert_eq!(res.factorization, "(x − 2)(x − 3)");
    }

    #[test]
    fn test_quadratic_even_b_one_root_and_complex() {
        let one = solve_quadratic("1", "-4", "4");
        assert_eq!(one.kind, "one");
        assert!(one.is_even_b);
        assert!((one.d1 - 0.0).abs() < 1e-9);
        assert_eq!(one.factorization, "(x − 2)²");

        let complex = solve_quadratic("1", "2", "5");
        assert_eq!(complex.kind, "complex");
        assert!((complex.real_part + 1.0).abs() < 1e-9);
        assert!((complex.imag_part - 2.0).abs() < 1e-9);
    }

    #[test]
    fn test_vieta_reverse() {
        let res = solve_vieta_reverse("2", "3", "2");
        assert!(res.valid);
        assert_eq!(res.monic_equation, "x² − 5x + 6 = 0");
        assert_eq!(res.scaled_equation, "2x² − 10x + 12 = 0");
    }

    #[test]
    fn test_linear_percent_proportion_average() {
        let lin = solve_linear("2", "-6", "4");
        assert!(lin.valid && !lin.degenerate);
        assert!((lin.x - 5.0).abs() < 1e-9);

        let pct_of = solve_percent("of", "15", "200");
        assert!((pct_of.result - 30.0).abs() < 1e-9);

        let pct_whole = solve_percent("whole", "25", "50");
        assert!((pct_whole.result - 200.0).abs() < 1e-9);

        let pct_change = solve_percent("change", "10", "200");
        assert!((pct_change.plus_val - 220.0).abs() < 1e-9);
        assert!((pct_change.minus_val - 180.0).abs() < 1e-9);

        let prop = solve_proportion("4", "12", "5");
        assert!((prop.x - 15.0).abs() < 1e-9);

        let avg = solve_average("4, 5, 5, 3, 4");
        assert_eq!(avg.count, 5);
        assert!((avg.mean - 4.2).abs() < 1e-9);
        assert!((avg.median - 4.0).abs() < 1e-9);
    }
}
