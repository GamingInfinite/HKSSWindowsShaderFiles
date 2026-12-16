Shader "UI/BlendModes/Screen" {
	Properties {
		[PerRendererData] _MainTex ("Sprite Texture", 2D) = "white" {}
		_Color ("Tint", Color) = (1, 1, 1, 1)
		_StencilComp ("Stencil Comparison", Float) = 8
		_Stencil ("Stencil ID", Float) = 0
		_StencilOp ("Stencil Operation", Float) = 0
		_StencilWriteMask ("Stencil Write Mask", Float) = 255
		_StencilReadMask ("Stencil Read Mask", Float) = 255
		_ColorMask ("Color Mask", Float) = 15
	}
	SubShader {
		Tags {
			"IGNOREPROJECTOR"="true"
			"PreviewType"="Plane"
			"QUEUE"="Transparent"
			"RenderType"="Transparent"
		}
		LOD 950

		GrabPass {
			"_GrabTexture"
		}

		Pass {
			Blend SrcAlpha OneMinusSrcAlpha
			ZClip On
			ZWrite Off
			Cull Off
			ColorMask [_ColorMask]
			Stencil {
				ReadMask 0
				WriteMask 0
			}

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#pragma shader_feature DITHERING_NOISE
			#include "UnityCG.cginc"

			struct appdata
			{
				float4 vertex : POSITION;
				float4 color : COLOR;
				float2 texcoord : TEXCOORD0;
			};

			struct v2f
			{
				float4 position : SV_POSITION;
				float4 color : COLOR;
				float2 texcoord : TEXCOORD0;
				float4 screenPos : TEXCOORD1;
			};

			sampler2D _MainTex;
			float4 _MainTex_ST;
			sampler2D _GrabTexture;
			float4 _Color;

			v2f vert (appdata v)
			{
				v2f o;
				o.position = UnityObjectToClipPos(v.vertex);
				o.screenPos = ComputeGrabScreenPos(o.position);
				o.color = v.color * _Color;
				o.texcoord = TRANSFORM_TEX(v.texcoord, _MainTex);
				return o;
			}

			float4 frag (v2f i) : SV_Target
			{
				float4 src = tex2D(_MainTex, i.texcoord) * i.color;
				clip(src.a - 0.01);

				float3 dst = tex2Dproj(_GrabTexture, i.screenPos).rgb;

				float4 result;
				result.rgb = 1.0 - (1.0 - dst) * (1.0 - src.rgb);
				result.a = src.a;

				#if DITHERING_NOISE
				float noise = dot(i.position.xy, float2(0.06711056, 0.00583715));
				noise = frac(noise);
				noise = frac(noise * 52.98292);
				noise = noise * 0.00392157 - 0.00196078;
				result += noise;
				#endif

				return result;
			}
			ENDCG
		}
	}
	Fallback "Sprites/Approximate Screen"
}
