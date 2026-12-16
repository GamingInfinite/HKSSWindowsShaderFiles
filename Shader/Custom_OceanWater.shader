Shader "Custom/OceanWater" {
	Properties {
		_MainTex ("Texture", 2D) = "white" {}
		_Speed ("Flow Rate", Float) = 1
		_OffsetZ ("Offset Z", Float) = 1
		_WaveHeight ("Wave Height", Float) = 0
		_WaveSpeed ("Wave Speed", Float) = 1
		_WaveFrequency ("Wave Frequency", Float) = 1
		_WaveOffsetZ ("Wave Offset Z", Float) = 0
		[PerRendererData] _TintColor ("Tint Color", Color) = (1,1,1,1)
	}
	SubShader {
		Tags {
			"DisableBatching"="true"
			"IGNOREPROJECTOR"="true"
			"QUEUE"="Transparent"
			"RenderType"="Transparent"
		}
		LOD 100

		Pass {
			Blend SrcAlpha OneMinusSrcAlpha
			ZClip On
			ZWrite Off

			CGPROGRAM
			#pragma vertex vert
			#pragma fragment frag
			#include "UnityCG.cginc"

			struct appdata
			{
				float4 vertex : POSITION;
				float2 texcoord : TEXCOORD0;
				float4 color : COLOR;
			};

			struct v2f
			{
				float2 texcoord : TEXCOORD0;
				float4 position : SV_POSITION;
				float4 color : COLOR;
			};

			sampler2D _MainTex;
			float4 _MainTex_ST;
			float _Speed;
			float _OffsetZ;
			float _WaveHeight;
			float _WaveSpeed;
			float _WaveFrequency;
			float _WaveOffsetZ;
			float4 _TintColor;

			v2f vert (appdata v)
			{
				v2f o;

				float signFlip = determinant((float3x3)unity_ObjectToWorld) < 0.0 ? -1.0 : 1.0;

				float4 worldPos = mul(unity_ObjectToWorld, v.vertex);
				float scroll = worldPos.z * _OffsetZ + _WaveSpeed * _Time.y;
				float flow = _Speed * _Time.y;

				float wave = sin((worldPos.x + worldPos.z * _WaveOffsetZ) * _WaveFrequency + flow);

				float4 displacedLocal = v.vertex;
				displacedLocal.y = v.vertex.y + wave * _WaveHeight;
				float4 displacedWorld = mul(unity_ObjectToWorld, displacedLocal);

				o.texcoord = float2(worldPos.x * signFlip + scroll, v.texcoord.y) * _MainTex_ST.xy + _MainTex_ST.zw;
				o.position = mul(unity_MatrixVP, displacedWorld);
				o.color = v.color * _TintColor;
				return o;
			}

			float4 frag (v2f i) : SV_Target
			{
				return tex2D(_MainTex, i.texcoord) * i.color;
			}
			ENDCG
		}
	}
}
